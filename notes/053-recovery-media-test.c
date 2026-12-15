/* Host-only media driver. Modes 1..4 call C3 helpers; 5 sets the host work
 * copy to fixed bytes to model a guest FS update, without connecting 14/15. */
#ifndef RECOVERY_NATIVE_TEST
#include "053-recovery-record-faults.h"
#endif
#include "recovery-host.h"
#include <assert.h>
#ifdef RECOVERY_VM_TEST
#include "053-recovery-vm-entry.h"
static VM vm;
#define memory vm.memory
#define h vm.recovery
static uint8_t image[8192];
#else
static uint8_t memory[0x100000], image[8192];
#endif
static void emit(uint32_t n) {uint8_t b[4];rh_store(b,n);assert(fwrite(b,1,4,stdout)==4);}
int main(void) {
#ifndef RECOVERY_NATIVE_TEST
    rt_init();
#endif
#ifdef RECOVERY_VM_TEST
    init_vm(&vm);
#else
    RecoveryHost h;recovery_host_init(&h);
#endif
    uint8_t header[12];
    while(fread(header,1,12,stdin)==12){
        uint32_t op=rh_be(header),at=rh_be(header+4),mode=rh_be(header+8),result=0;
        assert(fread(memory,1,sizeof(memory),stdin)==sizeof(memory));
#ifndef RECOVERY_NATIVE_TEST
        rt_operation=op;
#endif
        RecoveryIoResult io=rh_result(0,0);bool missing=false;
        memset(image,0xA5,sizeof(image));
        if(mode==1||mode==2){io=rh_read_disk(image,mode==2,&missing);result=io.result;}
        else if(mode==3){memcpy(image,memory+0x6000,8192);io=rh_replace_disk((char*)memory+at+16,image);result=io.result;}
        else if(mode==4){io=rh_delete_known((char*)memory+at+16);result=io.result;}
        else if(mode==5){
            assert(h.state==2&&h.edited);
#ifdef RECOVERY_VM_TEST
            for(uint32_t block=0;block<16;block++)assert(rv_syscall(&vm,15,0x6000+512*block,block)==0);
#else
            memcpy(h.edited,memory+0x6000,8192);
#endif
        }
        else if(mode==6){recovery_host_dispose(&h);recovery_host_dispose(&h);recovery_host_init(&h);}
#ifdef RECOVERY_VM_TEST
        else result=rv_syscall(&vm,16,op,at);
#else
        else result=recovery_host_dispatch(&h,memory,sizeof(memory),op,at);
#endif
        uint32_t fields[]={result,h.state,h.failure,h.stage,h.owned,h.source,h.view_kind,
                           h.original!=NULL,h.edited!=NULL,(uint32_t)h.partial_count,
                           io.stage,missing,io.removed,io.id_removed};
        for(unsigned i=0;i<14;i++)emit(fields[i]);
#ifndef RECOVERY_NATIVE_TEST
        emit(rt_allocations);emit(rt_fds);emit(rt_fired);
#else
        emit((h.original!=NULL)+(h.edited!=NULL));emit(0);emit(0);
#endif
        assert(fwrite(memory,1,sizeof(memory),stdout)==sizeof(memory));
        assert(fwrite(image,1,sizeof(image),stdout)==sizeof(image));
        if(h.original)assert(fwrite(h.original,1,8192,stdout)==8192);
        if(h.edited)assert(fwrite(h.edited,1,8192,stdout)==8192);
        assert(fflush(stdout)==0);
    }
    recovery_host_dispose(&h);recovery_host_dispose(&h);
#ifndef RECOVERY_NATIVE_TEST
    fprintf(stderr,"resources allocations=%u fds=%u opens=%u closes=%u fired=%u second=%u\n",rt_allocations,rt_fds,rt_opens,rt_closes,rt_fired,rt_second_fired);
    assert(!rt_allocations&&!rt_fds&&rt_opens==rt_closes);
#endif
    return 0;
}
