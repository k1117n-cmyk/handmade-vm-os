/* Real OS I/O and real random IDs; isolated by the Python harness. */
#include "recovery-host.h"
#include <assert.h>
static uint8_t memory[0x100000];
static const uint32_t req=0x5900,body=0x5400;
static uint32_t call(RecoveryHost *h,uint32_t op,const char *id) {
    memset(memory+req,0,128);rh_store(memory+req,1);
    if(id)memcpy(memory+req+16,id,17);
    if(op==2){memcpy(memory+req+33,"memo.txt",9);rh_store(memory+req+8,body);rh_store(memory+req+12,5);memcpy(memory+body,"A\n\nB\n",5);}
    return recovery_host_dispatch(h,memory,sizeof(memory),op,req);
}
int main(int argc,char **argv) {
    bool missing=argc==2&&!strcmp(argv[1],"missing");
    RecoveryHost h;recovery_host_init(&h);char saved[17],restored[17];
    assert(call(&h,1,NULL)==0);memcpy(saved,memory+req+16,17);assert(rh_id(saved));
    assert(call(&h,2,saved)==0&&call(&h,6,saved)==0);
    for(unsigned i=0;i<8192;i++){assert(h.original[i]==(uint8_t)i);h.edited[i]=(uint8_t)(i^255);}
    assert(call(&h,7,saved)==0&&!recovery_host_child_blocked(&h));
    assert(call(&h,12,saved)==0&&rh_be(memory+req+104)==1);
    assert(call(&h,9,saved)==0&&h.view_kind==2);
    assert(call(&h,1,NULL)==0);memcpy(restored,memory+req+16,17);assert(strcmp(saved,restored));
    if(missing)assert(unlink("disk.img")==0); /* fixture mutation, not a product fallback */
    assert(call(&h,10,restored)==0&&h.state==4);
    assert(call(&h,11,restored)==0&&h.state==0&&!recovery_host_child_blocked(&h));
    assert(call(&h,12,saved)==0&&rh_be(memory+req+104)==0);
    assert(call(&h,8,NULL)==0);recovery_host_dispose(&h);recovery_host_dispose(&h);
    printf("%s\n%s\n",saved,restored);return 0;
}
