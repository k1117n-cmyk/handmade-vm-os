/* Normal OS bindings: no fault macros or runtime injection configuration. */
#include "recovery-host.h"
#include <assert.h>
static uint8_t memory[0x100000];
static const uint32_t req=0x5900,body=0x5400;
static void prepare(void) {memset(memory+req,0,128);rh_store(memory+req,1);}
int main(void) {
    RecoveryHost host;recovery_host_init(&host);uint32_t result;
    assert(rh_crc((const uint8_t*)"123456789",9)==0xCBF43926);
    prepare();assert(rh_dispatch_records(&host,memory,sizeof(memory),1,req,&result)&&result==0);
    char id[17];memcpy(id,memory+req+16,17);assert(rh_id(id));
    prepare();memcpy(memory+req+16,id,17);memcpy(memory+req+33,"memo.txt",9);
    rh_store(memory+req+8,body);rh_store(memory+req+12,5);memcpy(memory+body,"A\n\nB\n",5);
    assert(rh_dispatch_records(&host,memory,sizeof(memory),2,req,&result)&&result==0);
    prepare();memcpy(memory+req+16,id,17);rh_store(memory+req+8,body);rh_store(memory+req+12,512);
    memset(memory+body,0xA5,512);
    assert(rh_dispatch_records(&host,memory,sizeof(memory),4,req,&result)&&result==0);
    assert(rh_be(memory+req+96)==5&&!memcmp(memory+body,"A\n\nB\n",5));
    for(unsigned i=5;i<512;i++)assert(memory[body+i]==0xA5);
    prepare();assert(rh_dispatch_records(&host,memory,sizeof(memory),8,req,&result)&&result==0);
    assert(!recovery_host_child_blocked(&host));recovery_host_dispose(&host);recovery_host_dispose(&host);
    printf("%s\n",id);return 0;
}
