/* Execute the production recovery fragment and VM services. Test-only I/O
 * substitutions are never compiled into the product VM. */
#ifndef RECOVERY_NATIVE_TEST
#include "053-recovery-record-faults.h"
#endif
#define main vm_program_main
#include "vm.c"
#undef main
#include <assert.h>
static VM machine;
static uint8_t before[MEMORY_SIZE], service_before[MEMORY_SIZE];
enum { CONTROL, PARSE, ENCODE, DECODE, COMMIT, FS_MOUNT, ARM, READ_ONLY, HOST, CLEAR, PHASE_COUNT };
static uint32_t symbols[13];
static unsigned writes_by_phase[PHASE_COUNT], verb;
static bool got, decoded, protected_text;
static unsigned phase_for(uint32_t target) {
    for (unsigned i = 0; i < 13; ++i) if (target == symbols[i]) return i==12 ? CLEAR : i < 6 ? i + 1 : READ_ONLY;
    return CONTROL;
}
static bool between(uint32_t address, uint32_t first, uint32_t end) {
    return address >= first && address < end;
}
static bool write_allowed(unsigned phase, uint32_t address) {
    switch (phase) {
    case PARSE:
        return between(address,0x5000,0x50C0) || between(address,0x5300,0x5320) || between(address,0x5992,0x59A4);
    case ENCODE: return between(address,0x5400,0x5600);
    case DECODE: return between(address,0x5600,0x5801);
    case COMMIT:
        return verb==5 && got && decoded && (machine.memory[0x50c0]==0 || protected_text) && machine.memory[0x503b]==1 &&
            (address==0x50C0 || address==0x5991 || between(address,0x5100,0x5300));
    case FS_MOUNT:
        return between(address,0x6000,0x6620) || between(address,0x6680,0x66E0);
    case ARM: return between(address,0x5992,0x59A4);
    case CLEAR: return between(address,0x5992,0x59A4);
    case READ_ONLY: return false;
    case HOST: return between(address,0x5900,0x5980);
    default:
        return between(address,0x5000,0x5080) || between(address,0x5900,0x5980) ||
            between(address,0x59A4,0x59B5) ||
            (verb==7 && address==0x5991);
    }
}
static void compare_service(uint32_t first, uint32_t end) {
    assert(first<=end && end<=MEMORY_SIZE);
    assert(!memcmp(service_before,machine.memory,first));
    assert(!memcmp(service_before+end,machine.memory+end,MEMORY_SIZE-end));
}
int main(int argc, char **argv) {
    assert(argc == 8);
    FILE *layout = fopen(argv[7], "r"); assert(layout);
    for (unsigned i=0; i<13; ++i) assert(fscanf(layout,"%u",&symbols[i])==1);
    assert(fclose(layout)==0);
    bool poison = getenv("RECOVERY_POISON_FAILED") != NULL;
#ifndef RECOVERY_NATIVE_TEST
    rt_init();
#endif
    init_vm(&machine);
    memset(machine.memory, 0xA5, MEMORY_SIZE);
    assert(load_program_file(&machine, argv[1]));
    FILE *file = fopen(argv[2], "rb"); assert(file);
    assert(fread(machine.memory + 0x5000, 1, 0x1800, file) == 0x1800);
    assert(fgetc(file) == EOF && fclose(file) == 0);
    memcpy(before, machine.memory, sizeof(before));
    const char *input = (const char *)machine.memory + 0x5000;
    while (*input==' ') ++input;
    verb = !strncmp(input,"recover-text",12) ? 5 : !strncmp(input,"recover-disk",12) ? 6 : !strncmp(input,"forget",6) ? 7 : 3;
    for (unsigned i = 0; i < 8; i++) machine.regs[i] = 0x90 + i;
    FILE *trace = fopen(argv[4], "w"); assert(trace);
    unsigned fail_read = (unsigned)strtoul(argv[5], NULL, 10);
    unsigned fail_write = (unsigned)strtoul(argv[6], NULL, 10);
    unsigned reads = 0, writes = 0, steps = 0;
    uint32_t lowest = machine.sp, return_pc[3], return_sp[3], targets[3];
    unsigned depth = 0;
    while (machine.running) {
        uint32_t instruction; assert(++steps < 100000000 && fetch(&machine, &instruction));
        assert((instruction >> 28) != 7); /* no PUSH/POP data */
        bool service = (instruction & 0xFF000000) == 0x60000000;
        unsigned number = instruction & 0xFFFFF;
        uint32_t operation = machine.regs[0], previous_sp = machine.sp;
        bool failed_block = false;
        unsigned phase = depth ? phase_for(targets[0]) : CONTROL;
        if ((instruction & 0xFF000000) == 0x31000000) {
            uint32_t address = machine.regs[(instruction >> 20) & 15];
            if (!write_allowed(phase,address)) fprintf(stderr,"write policy: phase=%u pc=%X address=%X\n",phase,machine.pc-4,address);
            assert(write_allowed(phase,address)); ++writes_by_phase[phase];
        }
        uint32_t service_first = 0, service_end = 0;
        if (service) {
            memcpy(service_before,machine.memory,MEMORY_SIZE);
            if (number==16) {
                service_first=0x5900;service_end=0x5980;
                if (operation==4) {
                    uint32_t a=rh_be(machine.memory+0x5908), n=rh_be(machine.memory+0x590c);
                    assert(n==512 && (a==0x6400 || a==0x5400));
                }
            }
            if (number==14) {
                service_first=operation;service_end=operation+512;
                for (uint32_t i=service_first;i<service_end;++i) assert(write_allowed(phase,i));
            }
            assert(number == 1 || number == 3 || number == 14 || number == 15 || number == 16);
#ifndef RECOVERY_NATIVE_TEST
            rt_operation = number == 16 ? operation : number;
#endif
            if (number == 14 || number == 15) {
                fprintf(trace, "%c %u\n", number == 14 ? 'R' : 'W', machine.regs[1]);
                failed_block = number == 14 ? ++reads == fail_read : ++writes == fail_write;
            } else if (number == 16) fprintf(trace, "H %u\n", operation);
        }
        if ((instruction & 0xFF000000) == 0x69000000) {
            assert(depth < 3);
            targets[depth] = instruction & 0xFFFFF;
            unsigned entering=phase_for(targets[depth]);
            if (entering==COMMIT) assert(verb==5 && got && decoded);
            if (entering==FS_MOUNT) assert(verb==6);
            return_pc[depth] = machine.pc; return_sp[depth++] = machine.sp;
        }
        if (failed_block) { /* exact block failure ABI and FAILED transition */
            machine.regs[0] = machine.recovery.state == 0 ? 1 :
                rh_block_failure(&machine.recovery, 7, number == 14 ? 5 : 6);
        } else execute(&machine, decode(instruction));
        if (service) {
            if (number==16 && operation==4 && machine.regs[0]==0) {
                uint32_t a=rh_be(machine.memory+0x5908), n=rh_be(machine.memory+0x5960);
                assert(n<=512);
                /* Exclude exactly the validated returned payload and request. */
                for (uint32_t i=0;i<MEMORY_SIZE;++i)
                    if (!between(i,0x5900,0x5980) && !between(i,a,a+n))
                        assert(service_before[i]==machine.memory[i]);
                if (a==0x5400) got=true;
            } else compare_service(service_first,service_end);
            for (uint32_t i=service_first;i<service_end;++i)
                if (service_before[i]!=machine.memory[i]) ++writes_by_phase[number==16 ? HOST : phase];

        }
        if (service && number == 16) fprintf(trace, "=> %u\n", machine.regs[0]);
        if (instruction == 0x02000000) {
            assert(depth > 0); --depth;
            assert(machine.sp == previous_sp + 4 && machine.sp == return_sp[depth]);
            assert(machine.pc == return_pc[depth]);
            if (depth==0) {
                unsigned returned=phase_for(targets[0]);

                if (returned==DECODE) decoded=machine.regs[0]==0;
                if (targets[0]==symbols[8]) protected_text=machine.regs[0]==0;
                /* R0=1 is the only promised failed-helper result. Destroy all
                 * other registers/flags to expose accidental dependencies. */
                if (poison && machine.regs[0]==1 && (returned==PARSE || returned==DECODE || targets[0]==symbols[6] || targets[0]==symbols[7] || targets[0]==symbols[8])) {
                    for (unsigned i=1;i<8;++i) machine.regs[i]=0xD5000000u+i;
                    machine.zero_flag=!machine.zero_flag;
                }
            }
        }
        if (machine.sp < lowest) lowest = machine.sp;
        if (!machine.running) assert(instruction == 0x01000000);
#ifndef RECOVERY_NATIVE_TEST
        if (service) assert(!rt_fds && rt_opens == rt_closes);
#endif
    }
    assert(depth == 0 && machine.sp == MEMORY_SIZE && lowest >= MEMORY_SIZE - 12);
    assert(machine.recovery.state == 0 && !recovery_host_child_blocked(&machine.recovery));
    assert(!machine.recovery.original && !machine.recovery.edited);
    for (uint32_t i = 0; i < MEMORY_SIZE - 12; i++) {
        bool writable = (i >= 0x6000 && i <= 0x661F) ||
                        (i >= 0x6680 && i <= 0x66DF) ||
                        (i >= 0x5000 && i <= 0x50C2) ||
                        (i >= 0x5100 && i <= 0x531F) ||
                        (i >= 0x5400 && i <= 0x5800) ||
                        (i >= 0x5900 && i <= 0x59B4);
        if (!writable) assert(before[i] == machine.memory[i]);
    }
    assert(fclose(trace) == 0);
    char policy_path[4096]; assert(snprintf(policy_path,sizeof(policy_path),"%s.policy",argv[4])>0);
    FILE *policy=fopen(policy_path,"w");assert(policy);
    const char *names[]={"control","parse","encode","decode","commit","fs_mount","arm","read_only","host","clear"};
    fputs("{",policy);
    for (unsigned i=0;i<PHASE_COUNT;++i) fprintf(policy,"%s\"%s\":%u",i?",":"",names[i],writes_by_phase[i]);
    fputs("}\n",policy);assert(fclose(policy)==0);
    file = fopen(argv[3], "wb"); assert(file);
    fprintf(file, "%u %u\n", machine.sp, lowest);
    assert(fwrite(machine.memory + 0x5000, 1, 0x1800, file) == 0x1800);
    assert(fclose(file) == 0);
    recovery_host_dispose(&machine.recovery);
    recovery_host_dispose(&machine.recovery);
#ifndef RECOVERY_NATIVE_TEST
    assert(!rt_allocations && !rt_fds && rt_opens == rt_closes);
    const char *fn = getenv("RH_FAULT_FN");
    if (fn && strcmp(fn, "none")) assert(rt_fired);
    if (getenv("RH_SECOND_FN")) assert(rt_second_fired);
#endif
    return 0;
}
