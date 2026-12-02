/* Identical vectors run first against the component, then the real VM entry. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum Fault { NONE, OPEN_FAIL, END_FAIL, TELL_FAIL, POSITION_FAIL,
             SHORT_READ, READ_FLAG, SHORT_WRITE, WRITE_FLAG, CLOSE_FAIL };
static enum Fault fault;
static unsigned opens, opened, closes, seeks, transfers, cases;
static int byte_pattern = -1;
static FILE *test_open(const char *name, const char *mode) {
    assert(strcmp(name,"disk.img")==0);
    assert(strcmp(mode,"rb")==0 || strcmp(mode,"r+b")==0 || strcmp(mode,"wbx")==0);
    opens++;
    FILE *f = fault==OPEN_FAIL ? NULL : fopen(name,mode);
    if (f) opened++;
    return f;
}
static int test_seek(FILE *f,long offset,int origin) {
    seeks++;
    if ((origin==SEEK_END && fault==END_FAIL) ||
        (origin==SEEK_SET && fault==POSITION_FAIL)) return -1;
    return fseek(f,offset,origin);
}
static long test_tell(FILE *f) { return fault==TELL_FAIL ? -1 : ftell(f); }
static size_t test_read(void *p,size_t size,size_t n,FILE *f) {
    transfers++;return fread(p,size,fault==SHORT_READ?n-1:n,f);
}
static size_t test_write(const void *p,size_t size,size_t n,FILE *f) {
    transfers++;return fwrite(p,size,fault==SHORT_WRITE?n-1:n,f);
}
static int test_error(FILE *f) { return fault==READ_FLAG || fault==WRITE_FLAG || ferror(f); }
static int test_close(FILE *f) {
    closes++;int r=fclose(f);return fault==CLOSE_FAIL?EOF:r;
}
#define fopen test_open
#define fseek test_seek
#define ftell test_tell
#define fread test_read
#define fwrite test_write
#define ferror test_error
#define fclose test_close
#ifdef BLOCK_VM_TEST
#define main vm_program_main
#include "vm.c"
#undef main
#else
#include "block-storage.h"
#define MEMORY_SIZE (1024*1024)
#endif
#define main disk_creator_main
#include "../tools/create-disk-image.c"
#undef main
#undef fopen
#undef fseek
#undef ftell
#undef fread
#undef fwrite
#undef ferror
#undef fclose

static uint8_t memory[MEMORY_SIZE], expected[MEMORY_SIZE], disk[8193], actual[8194];
static void put_disk(int length) {
    unlink("disk.img");
    if(length<0)return;
    FILE *f=fopen("disk.img","wb");assert(f);
    assert(fwrite(disk,1,(size_t)length,f)==(size_t)length && fclose(f)==0);
}
static void check_disk(const uint8_t *bytes,size_t length) {
    FILE *f=fopen("disk.img","rb");assert(f);
    size_t n=fread(actual,1,sizeof(actual),f);
    assert(n==length && feof(f) && !ferror(f) && fclose(f)==0);
    assert(memcmp(actual,bytes,n)==0);
}
static void check(unsigned op,uint32_t address,uint32_t block,int length,
                  enum Fault failure,bool success,bool valid) {
    for(unsigned i=0;i<sizeof(disk);i++)disk[i]=byte_pattern==-2?(uint8_t)i:byte_pattern<0?(uint8_t)(i*7+19):(uint8_t)byte_pattern;
    put_disk(length);memset(memory,0xA5,sizeof(memory));
    if(address<=MEMORY_SIZE-512)for(unsigned i=0;i<512;i++)memory[address+i]=byte_pattern==-2?(uint8_t)i:byte_pattern<0?(uint8_t)(i*3+1):(uint8_t)byte_pattern;
#ifdef BLOCK_VM_TEST
    static VM vm, want;
    init_vm(&vm);memcpy(vm.memory,memory,sizeof(memory));
    write_inst(&vm,0x100,0x60000000u|op);vm.pc=0x100;
    for(unsigned i=0;i<8;i++)vm.regs[i]=0x91+i;
    vm.regs[0]=address;vm.regs[1]=block;vm.sp=0xFFF00;
    vm.zero_flag=cases%2!=0;vm.is_child=cases%2!=0;
    uint32_t instruction;assert(fetch(&vm,&instruction));want=vm;
    memcpy(memory,vm.memory,sizeof(memory));
#endif
    memcpy(expected,memory,sizeof(memory));
    if(success && op==14)memcpy(expected+address,disk+block*512,512);
    opens=opened=closes=seeks=transfers=0;fault=failure;
#ifdef BLOCK_VM_TEST
    want.regs[0]=success?0:1;memcpy(want.memory,expected,sizeof(expected));
    execute(&vm,decode(instruction));assert(memcmp(&vm,&want,sizeof(vm))==0);
#else
    uint32_t r=op==14?read_block(memory,sizeof(memory),address,block):
                      write_block(memory,sizeof(memory),address,block);
    assert(r==(success?0u:1u));assert(memcmp(memory,expected,sizeof(memory))==0);
#endif
    assert(opens==(valid?1u:0u));assert(closes==opened);
    if(!valid || failure==OPEN_FAIL || failure==END_FAIL || failure==TELL_FAIL ||
       failure==POSITION_FAIL || length!=8192)assert(transfers==0);
    fault=NONE;
    if(length>=0 && (op==14 || !valid || failure==OPEN_FAIL || failure==END_FAIL ||
       failure==TELL_FAIL || failure==POSITION_FAIL || length!=8192))check_disk(disk,(size_t)length);
    if(success && op==15){memcpy(disk+block*512,memory+address,512);check_disk(disk,8192);}
    if(length<0)assert(access("disk.img",F_OK)!=0);
    cases++;
}
int main(void) {
    char dir[]="/tmp/050-block-XXXXXX";assert(mkdtemp(dir) && chdir(dir)==0);
    const uint32_t addresses[]={0,1,0x5000,MEMORY_SIZE-512,MEMORY_SIZE-511,MEMORY_SIZE,UINT32_MAX};
    const uint32_t blocks[]={0,1,15,16,UINT32_MAX};
    for(unsigned op=14;op<=15;op++) {
        for(unsigned a=0;a<sizeof(addresses)/sizeof(*addresses);a++)
            for(unsigned b=0;b<sizeof(blocks)/sizeof(*blocks);b++) {
                bool valid=addresses[a]<=MEMORY_SIZE-512 && blocks[b]<16;
                check(op,addresses[a],blocks[b],8192,NONE,valid,valid);
            }
        for(int length=-1;length<=8193;length+=(length==-1?1:length==0?8191:1))
            check(op,0x5000,15,length,NONE,length==8192,true);
        for(enum Fault f=OPEN_FAIL;f<=CLOSE_FAIL;f++) {
            if((op==14 && (f==SHORT_WRITE||f==WRITE_FLAG)) ||
               (op==15 && (f==SHORT_READ||f==READ_FLAG)))continue;
            check(op,0x5000,15,8192,f,false,true);
        }
    }
    for(byte_pattern=0;byte_pattern<=255;byte_pattern+=255) {
        check(14,0x5000,15,8192,NONE,true,true);
        check(15,0x5000,15,8192,NONE,true,true);
    }
    /* Exact 00..FF twice: read and write through host and VM entry. */
    byte_pattern=-2;
    check(14,0x5000,15,8192,NONE,true,true);
    check(15,0x5000,15,8192,NONE,true,true);
    byte_pattern=-1;
    unsigned entry_cases=cases;
    /* Small host arrays still require a complete block, without arithmetic wrap. */
    uint8_t small[512];memset(small,0xAA,sizeof(small));
    opens=0;assert(read_block(small,511,0,0)==1 && write_block(small,512,1,0)==1 && opens==0);
    cases+=2;
    unsigned storage_cases=cases;
    /* The creator uses the same injected I/O boundary; real files are independently read. */
    const enum Fault failures[]={NONE,OPEN_FAIL,SHORT_WRITE,WRITE_FLAG,CLOSE_FAIL};
    for(unsigned i=0;i<sizeof(failures)/sizeof(*failures);i++) {
        unlink("disk.img");fault=failures[i];opens=opened=closes=0;
        assert(create_disk_image("disk.img")== (fault==NONE?0:1));
        assert(opens==1 && closes==opened);fault=NONE;
        if(failures[i]==NONE){memset(disk,0,8192);check_disk(disk,8192);}
        cases++;
    }
    memset(disk,0x5A,8192);put_disk(8192);fault=NONE;
    assert(create_disk_image("disk.img")==1);check_disk(disk,8192);cases++;
    assert(unlink("disk.img")==0 && chdir("/")==0 && rmdir(dir)==0);
#ifdef BLOCK_VM_TEST
    printf("block storage VM: %u cases passed\n",entry_cases);
    printf("host small arrays: %u cases passed (not VM entries)\n",storage_cases-entry_cases);
#else
    (void)entry_cases;
    printf("block storage host: %u cases passed\n",storage_cases);
#endif
    printf("creator component: %u cases passed\n",cases-storage_cases);
    return 0;
}
