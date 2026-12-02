/* Run real guest instructions and expose the declared data region and state. */
#include <assert.h>
#define main vm_program_main
#include "vm.c"
#undef main
static VM machine;
static uint8_t before[MEMORY_SIZE];
int main(int argc,char **argv) {
    assert(argc==4);init_vm(&machine);assert(load_program_file(&machine,argv[1]));
    FILE *seed=fopen(argv[2],"rb");assert(seed);
    assert(fread(machine.memory+0x5000,1,0x282,seed)==0x282);
    assert(fgetc(seed)==EOF && fclose(seed)==0);
    for(unsigned i=0;i<8;i++)machine.regs[i]=0x90+i;
    memcpy(before,machine.memory,MEMORY_SIZE);
    uint32_t lowest=machine.sp;unsigned steps=0;
    while(machine.running) {
        uint32_t inst;assert(++steps<5000000 && fetch(&machine,&inst));
        execute(&machine,decode(inst));if(machine.sp<lowest)lowest=machine.sp;
        if(!machine.running)assert(inst==0x01000000 || (inst==0x60000002 && feof(stdin)));
    }
    assert(lowest>=MEMORY_SIZE-4);
    assert(machine.sp==(feof(stdin)?MEMORY_SIZE-4:MEMORY_SIZE));
    assert(memcmp(before,machine.memory,0x5000)==0);
    assert(memcmp(before+0x5282,machine.memory+0x5282,MEMORY_SIZE-4-0x5282)==0);
    FILE *out=fopen(argv[3],"wb");assert(out);
    for(unsigned i=0;i<8;i++)fprintf(out,"%u ",machine.regs[i]);
    fprintf(out,"%u %u %u\n",machine.sp,lowest,machine.zero_flag);
    assert(fwrite(machine.memory+0x5000,1,0x282,out)==0x282 && fclose(out)==0);
    return 0;
}
