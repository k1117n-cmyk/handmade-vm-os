/* Interactive product entry, production VM/host; fault substitutions only here. */
#ifndef RECOVERY_NATIVE_TEST
#include "053-recovery-record-faults.h"
#endif
#define main vm_program_main
#include "vm.c"
#undef main
#include <assert.h>
static VM machine;
static uint8_t before[MEMORY_SIZE], prior[MEMORY_SIZE];
static uint32_t symbol[20];
static bool range(uint32_t a,uint32_t lo,uint32_t end) { return a>=lo && a<end; }
static bool declared(uint32_t a) {
    return range(a,0x5000,0x50c3)||range(a,0x5100,0x5320)||range(a,0x5400,0x5801)||
        range(a,0x5900,0x59b5)||range(a,0x6000,0x6620)||range(a,0x6680,0x66e0);
}
/* Symbols: loop, init, read, clear, split, compare, management, edit,
 * encode, decode, commit, put, get, mount, arm, match, recover-match,
 * compare-protection, print-record, print-confirmation. */
static bool allowed(uint32_t target,uint32_t a) {
    if(target==symbol[1]) return declared(a) && a<0x6000;
    if(target==symbol[2]) return range(a,0x5000,0x5080)||range(a,0x50c1,0x50c3);
    if(target==symbol[3]||target==symbol[14]) return range(a,0x5992,0x59a4);
    if(target==symbol[4]) return range(a,0x5000,0x5080);
    if(target==symbol[5]||target==symbol[15]||target==symbol[16]||target==symbol[17]||target==symbol[18]||target==symbol[19]) return false;
    if(target==symbol[6]) return range(a,0x5000,0x50c0)||range(a,0x5300,0x5320)||range(a,0x5992,0x59a4);
    if(target==symbol[7]) return range(a,0x5080,0x50c1)||range(a,0x5100,0x5300)||a==0x5991;
    if(target==symbol[8]) return range(a,0x5400,0x5600);
    if(target==symbol[9]) return range(a,0x5600,0x5801);
    if(target==symbol[10]) return a==0x50c0||a==0x5991||range(a,0x5100,0x5300);
    if(target==symbol[11]||target==symbol[12]||target==symbol[13])
        return range(a,0x6000,0x6620)||range(a,0x6680,0x66e0)||(target==symbol[12]&&range(a,0x5400,0x5600));
    return declared(a) && a<0x6000; /* main/leaf requests, work-line preparation */
}
int main(int argc,char **argv) {
    assert(argc==5);
#ifndef RECOVERY_NATIVE_TEST
    rt_init();
#endif
    FILE *f=fopen(argv[4],"r"); assert(f);
    for(unsigned i=0;i<20;++i) assert(fscanf(f,"%u",&symbol[i])==1);
    assert(fclose(f)==0);
    init_vm(&machine); memset(machine.memory,0xa5,MEMORY_SIZE);
    assert(load_program_file(&machine,argv[1])); memcpy(before,machine.memory,MEMORY_SIZE);
    FILE *out=fopen(argv[2],"wb"),*trace=fopen(argv[3],"w"); assert(out&&trace);
    uint32_t lowest=machine.sp,return_pc[3],return_sp[3],targets[3];
    unsigned depth=0,steps=0,snapshots=0;
    while(machine.running) {
        if(machine.pc==symbol[0]) {
            assert(depth==0 && machine.sp==MEMORY_SIZE);
            assert(machine.recovery.state==0 && !machine.recovery.original && !machine.recovery.edited);
            assert(fwrite(machine.memory+0x5000,1,0x1800,out)==0x1800); ++snapshots;
        }
        uint32_t inst; assert(++steps<200000000 && fetch(&machine,&inst));
        assert((inst>>28)!=7); /* No data PUSH/POP. */
        uint32_t target=depth?targets[0]:0,pc=machine.pc-4,sp=machine.sp;
        if((inst&0xff000000)==0x31000000) {
            uint32_t a=machine.regs[(inst>>20)&15];
            if(!allowed(target,a)) fprintf(stderr,"write policy PC=%X target=%X address=%X\n",pc,target,a);
            assert(allowed(target,a));
        }
        bool service=(inst&0xff000000)==0x60000000;
        unsigned n=inst&0xfffff,op=machine.regs[0];
        uint32_t first=0,end=0,body=0,length=0;
        if(service) {
            assert(n==1||n==2||n==3||n==14||n==15||n==16);
            memcpy(prior,machine.memory,MEMORY_SIZE);
            if(n==14) { first=op;end=first+512;assert(end<=MEMORY_SIZE);
                for(uint32_t a=first;a<end;++a) assert(allowed(target,a)); }
            if(n==16) {
                first=0x5900;end=0x5980;
                if(op==4) {body=rh_be(machine.memory+0x5908);assert(body==0x5400||body==0x6400);}
            }
#ifndef RECOVERY_NATIVE_TEST
            rt_operation=n==16?op:n;
#endif
        }
        if((inst&0xff000000)==0x69000000) {
            assert(depth<3); targets[depth]=inst&0xfffff;
            fprintf(trace,"CALL %X %X %u\n",pc,targets[depth],depth+1);
            return_pc[depth]=machine.pc;return_sp[depth++]=sp;
        }
        execute(&machine,decode(inst));
        if(service) {
            if(n==16 && op==4 && machine.regs[0]==0) {length=rh_be(machine.memory+0x5960);assert(length<=512);}
            if(length) {
                assert(body+length<=MEMORY_SIZE);
                for(uint32_t a=0;a<MEMORY_SIZE;++a)
                    if(!range(a,first,end)&&!range(a,body,body+length)) assert(prior[a]==machine.memory[a]);
            } else {
                assert(!memcmp(prior,machine.memory,first));
                assert(!memcmp(prior+end,machine.memory+end,MEMORY_SIZE-end));
            }
            if(n>=14) fprintf(trace,"SERVICE %u %u => %u\n",n,op,machine.regs[0]);
#ifndef RECOVERY_NATIVE_TEST
            assert(!rt_fds && rt_opens==rt_closes);
#endif
        }
        if(inst==0x02000000) {
            assert(depth); --depth;
            assert(machine.pc==return_pc[depth] && machine.sp==return_sp[depth] && machine.sp==sp+4);
            /* Only R0 is contracted on failure of management and decoder. */
            if(!depth && machine.regs[0]==1 && (targets[0]==symbol[6]||targets[0]==symbol[9])) {
                for(unsigned i=1;i<8;++i) machine.regs[i]=0xd5000000u+i;
                machine.zero_flag=!machine.zero_flag;
            }
        }
        if(machine.sp<lowest) lowest=machine.sp;
        if(!machine.running) assert(inst==0x01000000||(inst==0x60000002&&feof(stdin)));
    }
    assert(machine.sp==(feof(stdin)?MEMORY_SIZE-4:MEMORY_SIZE));
    assert(depth==(feof(stdin)?1u:0u) && lowest>=MEMORY_SIZE-12);
    for(uint32_t a=0;a<MEMORY_SIZE-12;++a) if(!declared(a)) assert(before[a]==machine.memory[a]);
    assert(fwrite(machine.memory+0x5000,1,0x1800,out)==0x1800);assert(fclose(out)==0);
    fprintf(trace,"END SP=%X minSP=%X snapshots=%u\n",machine.sp,lowest,snapshots);assert(fclose(trace)==0);
    recovery_host_dispose(&machine.recovery); recovery_host_dispose(&machine.recovery);
    assert(!machine.recovery.original && !machine.recovery.edited);
#ifndef RECOVERY_NATIVE_TEST
    assert(!rt_allocations&&!rt_fds&&rt_opens==rt_closes);
    if(getenv("RH_FAULT_FN")) assert(rt_fired);
    if(getenv("RH_SECOND_FN")) assert(rt_second_fired);
#endif
    return 0;
}
