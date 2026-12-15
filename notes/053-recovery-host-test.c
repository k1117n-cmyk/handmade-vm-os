/* Record vectors: host record boundary or actual VM management entry. */
#include "053-recovery-record-faults.h"
#include "recovery-host.h"
#include <stdio.h>
#ifdef RECOVERY_VM_TEST
#include "053-recovery-vm-entry.h"
static VM vm;
#define memory vm.memory
#define host vm.recovery
#else
static uint8_t memory[0x100000];
#endif
static void emit(uint32_t n) {uint8_t bytes[4];rh_store(bytes,n);assert(fwrite(bytes,1,4,stdout)==4);}
int main(void) {
    rt_init();
#ifdef RECOVERY_VM_TEST
    init_vm(&vm);
#else
    RecoveryHost host;recovery_host_init(&host);
#endif
    const char *s=getenv("RH_INITIAL_STATE");host.state=s?(uint32_t)strtoul(s,NULL,10):0;
    host.owned=host.state==1||host.state==2||host.state>=4;
    host.source=host.state==3||host.state==4;
    s=getenv("RH_OWNED");if(s)host.owned=atoi(s)!=0;
    if(host.owned)memcpy(host.id,"0011223344556677",17);
    if(host.source)memcpy(host.source_id,"8899aabbccddeeff",17);
    if(host.state>=2&&host.state<=6){
        host.view_kind=host.state==3||host.state==4?2:1;
        host.original=RH_MALLOC(8192);assert(host.original);memset(host.original,0xAB,8192);
        if(host.view_kind==1){host.edited=RH_MALLOC(8192);assert(host.edited);memset(host.edited,0xCD,8192);}
    }
    rt_io=0;
    uint8_t header[12];
    while(fread(header,1,12,stdin)==12){
        uint32_t op=rh_be(header),at=rh_be(header+4),mode=rh_be(header+8),result=0xDEADBEEF;
        assert(fread(memory,1,sizeof(memory),stdin)==sizeof(memory));rt_operation=op;
        bool handled=true;
        if(mode==1){RecoveryCall c;result=rh_prepare_call(&c,memory,sizeof(memory),op,at)?0:1;}
        else if(mode==2){RecoveryCall c;result=rh_prepare_call(&c,memory,sizeof(memory),op,at)?rh_state_result(&host,&c):1;}
        else if(mode==3){recovery_host_dispose(&host);recovery_host_dispose(&host);recovery_host_init(&host);result=0;}
#ifdef RECOVERY_VM_TEST
        else {
            /* Keep stage-3 routing probes distinct from public service calls. */
            handled=!(op>=1&&op<=15&&op!=1&&op!=2&&op!=3&&op!=4&&op!=5&&op!=8&&op!=15);
            if(handled)result=rv_syscall(&vm,16,op,at);
        }
#else
        else handled=rh_dispatch_records(&host,memory,sizeof(memory),op,at,&result);
#endif
        uint32_t fields[]={handled,result,host.state,host.failure,host.stage,host.owned,
                           recovery_host_child_blocked(&host),rt_allocations,rt_fds,rt_io,rt_random_calls,rt_fired};
        for(unsigned i=0;i<12;i++)emit(fields[i]);
        assert(fwrite(memory,1,sizeof(memory),stdout)==sizeof(memory));assert(fflush(stdout)==0);
    }
    recovery_host_dispose(&host);recovery_host_dispose(&host);
    fprintf(stderr,"resources allocations=%u fds=%u opens=%u closes=%u fired=%u random=%u\n",
            rt_allocations,rt_fds,rt_opens,rt_closes,rt_fired,rt_random_calls);
    assert(!rt_allocations&&!rt_fds&&rt_opens==rt_closes);
    return 0;
}
