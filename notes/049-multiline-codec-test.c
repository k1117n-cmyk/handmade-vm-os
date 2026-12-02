/* Execute actual assembled components; expose state for independent Python vectors. */
#include <assert.h>
#define main vm_program_main
#include "vm.c"
#undef main

static VM machine;
static uint8_t before[MEMORY_SIZE];

int main(int argc, char **argv) {
    assert(argc == 4);
    init_vm(&machine);
    assert(load_program_file(&machine, argv[1]));
    bool session = strcmp(argv[2], "--session") == 0;
    if (session) {
        machine.memory[0x20FF] = machine.memory[0x2801] = 0xA5;
    } else {
        FILE *seed = fopen(argv[2], "rb");
        assert(seed != NULL);
        assert(fread(machine.memory + 0x1FFF, 1, 0x803, seed) == 0x803);
        assert(fgetc(seed) == EOF && fclose(seed) == 0);
        for (unsigned i = 0; i < REGISTER_COUNT; i++) machine.regs[i] = 0x90 + i;
    }
    memcpy(before, machine.memory, MEMORY_SIZE);
    uint32_t lowest_sp = machine.sp;
    unsigned steps = 0;
    while (machine.running) {
        uint32_t instruction;
        assert(++steps < (session ? 100000000u : 2000000u) && fetch(&machine, &instruction));
        execute(&machine, decode(instruction));
        if (machine.sp < lowest_sp) lowest_sp = machine.sp;
        if (!machine.running) assert(instruction == 0x01000000 ||
                                     (session && instruction == 0x60000002 && feof(stdin)));
    }
    /* EOF halts inside read_line: its one return address remains on the stack. */
    assert(machine.sp == (session && feof(stdin) ? MEMORY_SIZE - 4 : MEMORY_SIZE));
    assert(lowest_sp >= MEMORY_SIZE - 12);
    /* No writes outside declared data and the three return addresses. */
    assert(memcmp(before, machine.memory, 0x2000) == 0);
    assert(memcmp(before + 0x2801, machine.memory + 0x2801,
                  MEMORY_SIZE - 12 - 0x2801) == 0);
    assert(memcmp(before + 0x20C3, machine.memory + 0x20C3, 0x3D) == 0);
    assert(memcmp(before + 0x2320, machine.memory + 0x2320, 0xE0) == 0);
    FILE *output = fopen(argv[3], "wb");
    assert(output != NULL);
    for (unsigned i = 0; i < REGISTER_COUNT; i++) fprintf(output, "%u ", machine.regs[i]);
    fprintf(output, "%u %u %u\n", machine.sp, lowest_sp, machine.zero_flag);
    assert(fwrite(machine.memory + 0x1FFF, 1, 0x803, output) == 0x803);
    assert(fclose(output) == 0);
    return 0;
}
