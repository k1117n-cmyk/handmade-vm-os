/* Day 53 shared FS relocation: actual guest ISA, same 052 vectors.
 * Seed 0x6000..0x741F; caller 0x7000..0x741F. FS reservations stay guarded. */
#include <assert.h>
#define main vm_program_main
#include "vm.c"
#undef main
static VM machine;
static uint8_t before[MEMORY_SIZE];
int main(int argc, char **argv) {
    assert(argc==8 || argc==10);
    init_vm(&machine);assert(load_program_file(&machine,argv[1]));
    memset(machine.memory+0x6000,0xA5,0x1420);
    FILE *seed=fopen(argv[2],"rb");assert(seed);
    assert(fread(machine.memory+0x6000,1,0x1420,seed)==0x1420);
    assert(fgetc(seed)==EOF && fclose(seed)==0);
    for(unsigned i=0;i<8;i++)machine.regs[i]=0x90+i;
    machine.regs[2]=(uint32_t)strtoul(argv[7],NULL,0);
    memcpy(before,machine.memory,MEMORY_SIZE);
    unsigned reads=0,writes=0,steps=0;uint32_t lowest=machine.sp;
    uint32_t initial_r2=machine.regs[2];bool stable_r2=getenv("FS_ASSERT_R2_STABLE")!=NULL;
    unsigned fail_read=(unsigned)strtoul(argv[4],NULL,10);
    unsigned fail_write=(unsigned)strtoul(argv[5],NULL,10);
    FILE *trace=fopen(argv[6],"w");assert(trace);
    while(machine.running) {
        uint32_t inst;assert(++steps<100000000 && fetch(&machine,&inst));
        if(inst==0x6000000E || inst==0x6000000F) {
            bool read=inst==0x6000000E;
            unsigned count=read?++reads:++writes;
            fprintf(trace,"%c %u\n",read?'R':'W',machine.regs[1]);
            if(read && argc==10 && count==strtoul(argv[8],NULL,10)) {
                uint8_t replacement[8192];FILE *f=fopen(argv[9],"rb");assert(f);
                assert(fread(replacement,1,sizeof(replacement),f)==sizeof(replacement));
                assert(fgetc(f)==EOF && fclose(f)==0);
                f=fopen("disk.img","wb");assert(f);
                assert(fwrite(replacement,1,sizeof(replacement),f)==sizeof(replacement));
                assert(fclose(f)==0);
            }
            if(count==(read?fail_read:fail_write))machine.regs[0]=1;
            else execute(&machine,decode(inst));
        } else execute(&machine,decode(inst));
        if(stable_r2)assert(machine.regs[2]==initial_r2);
        if(machine.sp<lowest)lowest=machine.sp;
        if(!machine.running)assert(inst==0x01000000 || (inst==0x60000002 && feof(stdin)));
    }
    assert(fclose(trace)==0);
    assert(lowest>=MEMORY_SIZE-12);
    assert(machine.sp==(feof(stdin)?MEMORY_SIZE-4:MEMORY_SIZE));
    /* Python checks the caller region against exact operation-specific expectations.
       This guard covers code/constants, all reserved FS scratch and outer memory. */
    for(unsigned i=0;i<MEMORY_SIZE-12;i++) {
        bool allowed=((i>=0x6000 && i<0x6620) || (i>=0x6680 && i<0x66E0)) || (i>=0x7000 && i<0x7420);
        if(!allowed)assert(machine.memory[i]==before[i]);
    }
    FILE *out=fopen(argv[3],"wb");assert(out);
    for(unsigned i=0;i<8;i++)fprintf(out,"%u ",machine.regs[i]);
    fprintf(out,"%u %u %u %u %u %u\n",machine.sp,lowest,machine.zero_flag,machine.pc,reads,writes);
    assert(fwrite(machine.memory+0x6000,1,0x1420,out)==0x1420 && fclose(out)==0);
    return 0;
}
