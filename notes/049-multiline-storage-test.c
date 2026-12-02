/* The same vectors first exercise the host component, then the actual VM entry. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum Fault { NONE, OPEN_FAIL, READ_FAIL, SHORT_WRITE, WRITE_FLAG, PROBE_FAIL, CLOSE_FAIL };
static enum Fault fault;
static unsigned opens, opened, closes, probes;
static char active_name[32] = "memo.txt";
static FILE *test_fopen(const char *name, const char *mode) {
    assert(strcmp(name, active_name) == 0);
    assert(strcmp(mode, "rb") == 0 || strcmp(mode, "wb") == 0);
    opens++;
    FILE *file = fault == OPEN_FAIL ? NULL : fopen(name, mode);
    if (file) opened++;
    return file;
}
static size_t test_fread(void *p, size_t size, size_t n, FILE *f) {
    return fread(p, size, fault == READ_FAIL && n ? 1 : n, f);
}
static size_t test_fwrite(const void *p, size_t size, size_t n, FILE *f) {
    return fwrite(p, size, fault == SHORT_WRITE && n ? n - 1 : n, f);
}
static int test_ferror(FILE *f) {
    return fault == READ_FAIL || fault == WRITE_FLAG ||
           (fault == PROBE_FAIL && probes != 0) || ferror(f);
}
static int test_fgetc(FILE *f) { probes++; return fault == PROBE_FAIL ? EOF : fgetc(f); }
static int test_fclose(FILE *f) {
    closes++;
    int result = fclose(f);
    return fault == CLOSE_FAIL ? EOF : result;
}
#define fopen test_fopen
#define fread test_fread
#define fwrite test_fwrite
#define ferror test_ferror
#define fgetc test_fgetc
#define fclose test_fclose
#ifdef BYTE_STORAGE_VM_TEST
#define main vm_program_main
#include "vm.c"
#undef main
#else
#include "named-byte-storage.h"
#define MEMORY_SIZE (1024 * 1024)
#endif
#undef fopen
#undef fread
#undef fwrite
#undef ferror
#undef fgetc
#undef fclose

static uint8_t memory[MEMORY_SIZE], expected[MEMORY_SIZE], file_bytes[1024];
static unsigned count;
static void put_file(size_t length) {
    FILE *f = fopen(active_name, "wb"); assert(f);
    assert(fwrite(file_bytes, 1, length, f) == length && fclose(f) == 0);
}
static void check_file(const uint8_t *bytes, size_t length) {
    uint8_t data[1025]; FILE *f = fopen(active_name, "rb"); assert(f);
    size_t n = fread(data, 1, sizeof(data), f);
    assert(feof(f) && !ferror(f) && fclose(f) == 0);
    assert(n == length && memcmp(data, bytes, n) == 0);
}
static void seed(uint32_t name) {
    strcpy(active_name,"memo.txt");
    memset(memory, 0xA5, sizeof(memory));
    for (unsigned i = 0; i < 512; i++) memory[0x2400+i] = (uint8_t)i;
    if (name <= MEMORY_SIZE - 32) {
        memset(memory + name, 0, 32);
        memcpy(memory + name, "memo.txt", 8);
    }
}
static void check(const char *name, unsigned op, uint32_t body, uint32_t na,
                  uint32_t width, size_t file_length, enum Fault failure,
                  bool success, unsigned expected_opens) {
    put_file(file_length);
    memcpy(expected, memory, sizeof(memory));
    if (success && op == 13 && file_length) memcpy(expected + body, file_bytes, file_length);
    opens = opened = closes = probes = 0;
    fault = failure;
    uint32_t actual = 0xDEAD;
#ifdef BYTE_STORAGE_VM_TEST
    static VM vm, expected_vm;
    init_vm(&vm); memcpy(vm.memory, memory, MEMORY_SIZE);
    for (unsigned i=0; i<8; i++) vm.regs[i]=0xA0+i;
    vm.regs[0]=body; vm.regs[1]=na; vm.regs[2]=width;
    vm.pc=0x234; vm.sp=0xFFF00; vm.zero_flag=count%2!=0; vm.is_child=count%2!=0;
    expected_vm=vm; memcpy(expected_vm.memory,expected,MEMORY_SIZE);
    expected_vm.regs[0]=success?0:1;
    if (success && op==13) expected_vm.regs[2]=(uint32_t)file_length;
    execute(&vm,decode(0x60000000u|op));
    assert(memcmp(&vm,&expected_vm,sizeof(vm))==0);
    actual=vm.regs[2];
#else
    uint32_t result=op==12?save_named_bytes(memory,MEMORY_SIZE,body,na,width):
        load_named_bytes(memory,MEMORY_SIZE,body,na,width,&actual);
    assert(result==(success?0u:1u));
    assert(memcmp(memory,expected,MEMORY_SIZE)==0);
#endif
    assert(opens==expected_opens && closes==opened);
    if (op==13) {
#ifdef BYTE_STORAGE_VM_TEST
        assert(actual==(success?(uint32_t)file_length:width));
#else
        assert(actual==(success?(uint32_t)file_length:0xDEADu));
#endif
    }
    if (failure==PROBE_FAIL && expected_opens) assert(probes==1);
    fault=NONE;
    if (success && op==12) check_file(memory+body,width);
    if (op==13 || expected_opens==0 || failure==OPEN_FAIL) check_file(file_bytes,file_length);
    printf("named-byte %s: %s OK\n",
#ifdef BYTE_STORAGE_VM_TEST
           "VM",
#else
           "component",
#endif
           name);
    assert(remove(active_name)==0);
    count++;
}
int main(void) {
    char directory[]="/tmp/named-byte-XXXXXX", old[4096];
    assert(getcwd(old,sizeof(old)) && mkdtemp(directory) && chdir(directory)==0);
    for (size_t i=0; i<sizeof(file_bytes); i++) file_bytes[i]=(uint8_t)(i*37);
    const uint32_t widths[]={0,1,511,512,513};
    char label[160];
    for (size_t i=0; i<5; i++) {
        seed(0x2300); snprintf(label,sizeof(label),"save length %u",widths[i]);
        check(label,12,0x2400,0x2300,widths[i],7,NONE,widths[i]<=512,widths[i]<=512);
        for (size_t j=0; j<5; j++) {
            seed(0x2300); snprintf(label,sizeof(label),"load length %u capacity %u",widths[i],widths[j]);
            check(label,13,0x2400,0x2300,widths[j],widths[i],NONE,widths[j]<=512&&widths[i]<=widths[j],widths[j]<=512);
        }
    }
    const uint32_t addresses[]={0,MEMORY_SIZE-512,MEMORY_SIZE-511,MEMORY_SIZE-1,MEMORY_SIZE,MEMORY_SIZE+1,UINT32_MAX};
    for (unsigned op=12; op<=13; op++) for (size_t i=0; i<7; i++) for (size_t j=0; j<3; j++) {
        uint32_t width=j==0?0:j==1?1:512;
        bool valid=addresses[i]<=MEMORY_SIZE&&width<=MEMORY_SIZE-addresses[i];
        seed(0x2300); snprintf(label,sizeof(label),"op %u address %u width %u",op,addresses[i],width);
        check(label,op,addresses[i],0x2300,width,0,NONE,valid,valid);
    }
    for (unsigned op=12; op<=13; op++) {
        const uint32_t nas[]={0,MEMORY_SIZE-32,MEMORY_SIZE-31,MEMORY_SIZE,UINT32_MAX,0x2400,0x2401};
        for (size_t i=0;i<7;i++) {
            seed(nas[i]); bool valid=nas[i]<=MEMORY_SIZE-32;
            snprintf(label,sizeof(label),"op %u name address %u overlap",op,nas[i]);
            check(label,op,0x2400,nas[i],32,31,NONE,valid,valid);
        }
        const size_t name_lengths[]={0,1,31,32};
        for (size_t ni=0;ni<4;ni++) {
            size_t n=name_lengths[ni];seed(0x2300);memset(memory+0x2300,'a',32);
            bool valid=n>=1&&n<=31;
            if(n<32)memory[0x2300+n]=0;
            if(valid){memset(active_name,'a',n);active_name[n]=0;}
            snprintf(label,sizeof(label),"op %u name length %zu",op,n);
            check(label,op,0x2400,0x2300,1,1,NONE,valid,valid);
        }
        seed(0x2300);strcpy(active_name,"A0.z_-");memset(memory+0x2300,0,32);memcpy(memory+0x2300,active_name,6);
        check(op==12?"save name punctuation":"load name punctuation",op,0x2400,0x2300,1,1,NONE,true,1);
        const uint8_t bad[]={'.','/','\\',' ','\t','"',128,255};
        for(size_t i=0;i<sizeof(bad);i++) for(unsigned at=0;at<2;at++) {
            seed(0x2300);memory[0x2300+at]=bad[i];
            if(at==1&&bad[i]=='.') continue;
            snprintf(label,sizeof(label),"op %u bad name byte %u position %u",op,bad[i],at);
            check(label,op,0x2400,0x2300,1,3,NONE,false,0);
        }
    }
    for (unsigned op=12;op<=13;op++) {
        const enum Fault faults[]={OPEN_FAIL,READ_FAIL,SHORT_WRITE,WRITE_FLAG,PROBE_FAIL,CLOSE_FAIL};
        for(size_t i=0;i<6;i++) {
            enum Fault f=faults[i];
            if((op==12&&(f==READ_FAIL||f==PROBE_FAIL))||(op==13&&(f==SHORT_WRITE||f==WRITE_FLAG))) continue;
            seed(0x2300);snprintf(label,sizeof(label),"op %u fault %u",op,(unsigned)f);
            check(label,op,0x2400,0x2300,8,op==13?8:3,f,false,1);
        }
        seed(0x2300);check(op==12?"empty close failure save":"empty close failure load",op,MEMORY_SIZE,0x2300,0,0,CLOSE_FAIL,false,1);
    }
    assert(chdir(old)==0 && rmdir(directory)==0);
    printf("named-byte %s: %u cases passed\n",
#ifdef BYTE_STORAGE_VM_TEST
           "VM",
#else
           "component",
#endif
           count);
    return 0;
}
