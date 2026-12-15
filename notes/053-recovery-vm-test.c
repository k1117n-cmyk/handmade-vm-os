/* State routing, child ownership, and real VM termination paths. Each named
 * case runs in its own process/directory; Python supplies independent files. */
#ifndef RECOVERY_NATIVE_TEST
#include "053-recovery-record-faults.h"
#endif
#include "053-recovery-vm-entry.h"
#include <assert.h>
static VM vm;
static uint8_t expected[MEMORY_SIZE], old[8192], edited[8192];
static void finish(void) {
    recovery_host_dispose(&vm.recovery);
    recovery_host_dispose(&vm.recovery);
#ifndef RECOVERY_NATIVE_TEST
    assert(!rt_allocations && !rt_fds && rt_opens == rt_closes);
    printf("resources allocations=%u fds=%u opens=%u closes=%u\n",
           rt_allocations, rt_fds, rt_opens, rt_closes);
#endif
}
static void hold(unsigned state) {
    RecoveryHost *h = &vm.recovery;
    h->state = state;
    h->owned = state == 1 || state == 2 || state >= 4;
    h->source = state == 3 || state == 4;
    memcpy(h->id, "0011223344556677", 17);
    memcpy(h->source_id, "8899aabbccddeeff", 17);
    h->failure = 8; h->stage = 10;
    if (state >= 2) {
        h->view_kind = state == 3 || state == 4 ? 2 : 1;
        h->original = RH_MALLOC(8192); assert(h->original);
        memcpy(h->original, old, 8192);
        if (h->view_kind == 1) {
            h->edited = RH_MALLOC(8192); assert(h->edited);
            memcpy(h->edited, edited, 8192);
        }
    }
}
static void request(unsigned op, const char *id) {
    memset(vm.memory + 0x5900, 0, 128);
    rh_store(vm.memory + 0x5900, 1);
    if (id) memcpy(vm.memory + 0x5910, id, 17);
    assert(rv_syscall(&vm, 16, op, 0x5900) == 0);
}
static void prepare_live(unsigned state) {
    char id[17];
    const char *source = "8899aabbccddeeff";
    if (state == 3 || state == 4) {
        request(9, source);
        if (state == 3) return;
        request(1, NULL);
        memcpy(id, vm.recovery.id, sizeof(id));
        request(10, id);
        return;
    }
    request(1, NULL);
    memcpy(id, vm.recovery.id, sizeof(id));
    if (state == 1) return;
    memset(vm.memory + 0x5900, 0, 128);
    rh_store(vm.memory + 0x5900, 1);
    rh_store(vm.memory + 0x5908, 0x5400);
    rh_store(vm.memory + 0x590C, 2);
    memcpy(vm.memory + 0x5910, id, 17);
    memcpy(vm.memory + 0x5921, "memo.txt", 9);
    memcpy(vm.memory + 0x5400, "X\n", 2);
    uint32_t put_result = rv_syscall(&vm, 16, 2, 0x5900);
    if (put_result) fprintf(stderr, "PUT result=%u state=%u failure=%u stage=%u id=%s\n",put_result,vm.recovery.state,vm.recovery.failure,vm.recovery.stage,vm.recovery.id);
    assert(put_result == 0);
    request(6, id);
    if (state == 5) assert(rv_syscall(&vm, 14, MEMORY_SIZE, 0) == 1);
    if (state == 6) vm.recovery.state = 6; /* disposal only; fault transitions use media vectors */
}
int main(int argc, char **argv) {
    assert(argc >= 2);
#ifndef RECOVERY_NATIVE_TEST
    rt_init();
#endif
    init_vm(&vm);
    for (unsigned i = 0; i < 8192; i++) { old[i] = (uint8_t)i; edited[i] = (uint8_t)(i ^ 255); }
    if (!strcmp(argv[1], "block")) {
        assert(argc == 6);
        unsigned state = (unsigned)strtoul(argv[2], NULL, 0);
        unsigned op = (unsigned)strtoul(argv[3], NULL, 0);
        uint32_t at = (uint32_t)strtoul(argv[4], NULL, 0);
        uint32_t block = (uint32_t)strtoul(argv[5], NULL, 0);
        hold(state);
        memset(vm.memory, 0xA5, MEMORY_SIZE); memcpy(expected, vm.memory, MEMORY_SIZE);
        bool valid = block < 16 && at <= MEMORY_SIZE - 512;
        bool success = valid && (state == 0 || state == 2 || (op == 14 && (state == 3 || state == 4)));
        if (success && op == 14) memcpy(expected + at, (state == 2 ? edited : old) + 512 * block, 512);
        uint32_t r = rv_syscall(&vm, op, at, block);
        assert(r == (success ? 0u : 1u));
        assert(!memcmp(vm.memory, expected, MEMORY_SIZE));
        assert(vm.recovery.state == (state && !success ? (state == 6 ? 6 : 5) : state));
        if (state && !success) {
            assert(vm.recovery.stage == (op == 14 ? 5u : 6u));
            assert(vm.recovery.failure == (valid ? 4u : 1u));
            /* A subsequent COMMIT is rejected, preserving the held copies. */
            memset(vm.memory + 0x5900, 0, 128); rh_store(vm.memory + 0x5900, 1);
            memcpy(vm.memory + 0x5910, "0011223344556677", 17);
            assert(rv_syscall(&vm, 16, 7, 0x5900) == 4);
        } else assert(vm.recovery.failure == 8 && vm.recovery.stage == 10);
        if (vm.recovery.original) assert(!memcmp(vm.recovery.original, old, 8192));
        if (success && op == 15 && state == 2) memset(edited + block * 512, 0xA5, 512);
        if (vm.recovery.edited) assert(!memcmp(vm.recovery.edited, edited, 8192));
        if (state) {
            request(8, NULL);
            memset(vm.memory + 0x7000, 0xCC, 512);
            assert(rv_syscall(&vm, 14, 0x7000, 0) == 0);
            assert(!memcmp(vm.memory + 0x7000, old, 512));
        }
    } else if (!strcmp(argv[1], "child")) {
        assert(argc == 4);
        unsigned shape = (unsigned)strtoul(argv[2], NULL, 0);
        unsigned op = (unsigned)strtoul(argv[3], NULL, 0);
        /* Test ownership, not just state names, including an empty FAILED. */
        if (shape <= 6) hold(shape);
        else if (shape == 7) vm.recovery.owned = true;
        else if (shape == 8) vm.recovery.source = true;
        else if (shape == 9) vm.recovery.view_kind = 1;
        else if (shape == 10) { vm.recovery.original = RH_MALLOC(8192); assert(vm.recovery.original); }
        else vm.recovery.state = 5;
        vm.is_child = false; vm.regs[0] = 0x5400;
        memcpy(vm.memory + 0x5400, "memo.txt", 9);
        uint32_t regs[8]; for (unsigned i = 1; i < 8; i++) vm.regs[i] = 0x9000 + i;
        memcpy(regs, vm.regs, sizeof(regs));
        vm.pc = 0x1234; vm.sp = 0xFFF00; vm.zero_flag = true;
        bool blocked = shape != 0 && shape != 11;
        execute(&vm, decode(0x60000000u | op));
        assert(vm.regs[0] == (blocked ? 1u : 0u));
        assert(!memcmp(vm.regs + 1, regs + 1, 7 * sizeof(uint32_t)));
        assert(vm.pc == 0x1234 && vm.sp == 0xFFF00 && vm.zero_flag && vm.running && !vm.is_child);
        if (blocked) {
            request(8, NULL);
            vm.is_child = false; vm.regs[0] = 0x5400;
            execute(&vm, decode(0x60000000u | op)); assert(vm.regs[0] == 0);
        }
    } else if (!strcmp(argv[1], "child-end")) {
        assert(argc == 4);
        unsigned op = (unsigned)strtoul(argv[2], NULL, 0);
        vm.is_child = false; vm.regs[0] = 0x5400;
        memcpy(vm.memory + 0x5400, "memo.txt", 9);
        memcpy(expected, vm.memory, MEMORY_SIZE);
        execute(&vm, decode(0x60000000u | op));
        assert(vm.regs[0] == (!strcmp(argv[3], "halt") ? 0u : 1u));
        assert(!memcmp(vm.memory, expected, MEMORY_SIZE));
        assert(!vm.recovery.original && !vm.recovery.edited && !vm.recovery.state);
#ifndef RECOVERY_NATIVE_TEST
        assert(!rt_allocations && !rt_fds && rt_opens == rt_closes);
#endif
    } else if (!strcmp(argv[1], "end")) {
        assert(argc == 4);
        unsigned state = (unsigned)strtoul(argv[2], NULL, 0);
        prepare_live(state);
        vm.running = true; vm.is_child = false; vm.pc = 0;
        uint32_t instruction = 0x01000000;
        if (!strcmp(argv[3], "eof")) instruction = 0x60000002;
        else if (!strcmp(argv[3], "unknown")) instruction = 0xFF000000;
        else if (!strcmp(argv[3], "register")) instruction = 0x10F00000;
        else if (!strcmp(argv[3], "stack")) { instruction = 0x02000000; vm.sp = MEMORY_SIZE; }
        else if (!strcmp(argv[3], "fetch")) vm.pc = MEMORY_SIZE;
        else if (!strcmp(argv[3], "stopped")) vm.running = false;
        write_inst(&vm, 0, instruction);
        bool success = run(&vm);
        assert(success == !strcmp(argv[3], "halt"));
        RecoveryHost empty = {0}; assert(!memcmp(&vm.recovery, &empty, sizeof(empty)));
        /* Reinitialization happens only after disposal, with no inherited view. */
        init_vm(&vm); assert(!memcmp(&vm.recovery, &empty, sizeof(empty)));
    } else assert(false);
    finish();
    puts("PASS VM routing/lifetime");
    return 0;
}
