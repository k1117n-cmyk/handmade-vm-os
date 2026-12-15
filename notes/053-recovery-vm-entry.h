/* Test-only adapter: fetch and execute actual VM instructions, then verify the
 * preserved CPU fields. Restore the instruction slot before the service so
 * request/body vectors at every guest address remain unchanged. */
#ifndef RECOVERY_VM_ENTRY_TEST_H
#define RECOVERY_VM_ENTRY_TEST_H
#define main recovery_vm_program_main
#include "vm.c"
#undef main
#include <assert.h>
static uint32_t rv_calls;
static uint32_t rv_syscall(VM *vm, uint32_t number, uint32_t r0, uint32_t r1) {
#ifdef RECOVERY_BLOCK_HOST_TEST
    if (number == 14) return recovery_host_read_block(&vm->recovery, vm->memory, MEMORY_SIZE, r0, r1);
    if (number == 15) return recovery_host_write_block(&vm->recovery, vm->memory, MEMORY_SIZE, r0, r1);
#endif
    uint8_t saved[4];
    memcpy(saved, vm->memory, 4);
    write_inst(vm, 0, 0x60000000u | number);
    vm->pc = 0;
    uint32_t instruction;
    assert(fetch(vm, &instruction));
    memcpy(vm->memory, saved, 4);
    for (unsigned i = 0; i < 8; i++) vm->regs[i] = 0xA1000000u + i;
    vm->regs[0] = r0; vm->regs[1] = r1;
    vm->sp = 0xFFF00; vm->zero_flag = (rv_calls & 1) != 0;
    vm->running = true; vm->is_child = (rv_calls & 2) != 0;
    uint32_t regs[8]; memcpy(regs, vm->regs, sizeof(regs));
    bool zero = vm->zero_flag, child = vm->is_child;
    execute(vm, decode(instruction));
    assert(vm->pc == 4 && vm->sp == 0xFFF00 && vm->zero_flag == zero);
    assert(vm->running && vm->is_child == child);
    assert(!memcmp(vm->regs + 1, regs + 1, 7 * sizeof(uint32_t)));
    rv_calls++;
    return vm->regs[0];
}
#endif
