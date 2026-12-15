/* Execute expanded editor components with the production VM instruction engine.
 * No host storage or FS syscall is permitted in this stage-6 harness. */
#include <assert.h>
#define main vm_program_main
#include "vm.c"
#undef main

static VM machine;
static uint8_t before[MEMORY_SIZE];

int main(int argc, char **argv) {
    assert(argc == 4);
    const char *legacy = getenv("DISK_EDITOR_LEGACY");
    uint32_t base = legacy ? 0x4FFF : 0x5000;
    size_t length = legacy ? (strcmp(legacy, "edit") == 0 ? 0x302 : 0x803) : 0x1800;
    init_vm(&machine);
    memset(machine.memory, 0xA5, MEMORY_SIZE);
    assert(load_program_file(&machine, argv[1]));
    FILE *seed = fopen(argv[2], "rb");
    assert(seed);
    assert(fread(machine.memory + base, 1, length, seed) == length);
    assert(fgetc(seed) == EOF && fclose(seed) == 0);
    for (unsigned i = 0; i < REGISTER_COUNT; i++) machine.regs[i] = 0x90 + i;
    memcpy(before, machine.memory, MEMORY_SIZE);
    uint32_t lowest = machine.sp;
    unsigned steps = 0;
    while (machine.running) {
        uint32_t instruction;
        assert(++steps < 2000000 && fetch(&machine, &instruction));
        assert((instruction >> 28) != 7); /* no data PUSH/POP */
        if ((instruction & 0xFF000000) == 0x60000000)
            assert((instruction & 0xFFFFF) <= 3); /* no FS/host effects */
        uint32_t previous_sp = machine.sp;
        execute(&machine, decode(instruction));
        if (instruction == 0x02000000) assert(machine.sp == previous_sp + 4);
        if (machine.sp < lowest) lowest = machine.sp;
        if (!machine.running) assert(instruction == 0x01000000 ||
            (instruction == 0x60000002 && feof(stdin)));
    }
    assert(machine.sp == (feof(stdin) ? MEMORY_SIZE - 4 : MEMORY_SIZE));
    assert(lowest >= MEMORY_SIZE - 12);
    /* Every reserved/unused byte and all code/constants must remain unchanged. */
    for (uint32_t i = 0; i < MEMORY_SIZE - 12; i++) {
        bool writable = (i >= 0x5000 && i <= 0x50C2) ||
                        (i >= 0x5100 && i <= 0x531F) ||
                        (i >= 0x5400 && i <= 0x5800) ||
                        (i >= 0x5900 && i <= 0x59B4);
        if (!writable) assert(before[i] == machine.memory[i]);
    }
    FILE *out = fopen(argv[3], "wb");
    assert(out);
    for (unsigned i = 0; i < REGISTER_COUNT; i++) fprintf(out, "%u ", machine.regs[i]);
    fprintf(out, "%u %u %u\n", machine.sp, lowest, machine.zero_flag);
    assert(fwrite(machine.memory + base, 1, length, out) == length);
    assert(fclose(out) == 0);
    return 0;
}
