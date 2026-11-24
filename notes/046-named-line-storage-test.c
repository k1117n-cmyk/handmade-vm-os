/* Run first as an isolated component, then with -DNAMED_STORAGE_VM_TEST. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum Fault { NONE, OPEN_FAIL, READ_FAIL, WRITE_FAIL, CLOSE_FAIL };
static enum Fault fault;
static unsigned opens, opened, closes;

static FILE *test_fopen(const char *name, const char *mode) {
    opens++;
    FILE *file = fault == OPEN_FAIL ? NULL : fopen(name, mode);
    if (file != NULL) opened++;
    return file;
}
static size_t test_fread(void *ptr, size_t size, size_t count, FILE *file) {
    return fread(ptr, size, fault == READ_FAIL ? 1 : count, file);
}
static int test_ferror(FILE *file) {
    return fault == READ_FAIL || ferror(file);
}
static size_t test_fwrite(const void *ptr, size_t size, size_t count, FILE *file) {
    return fwrite(ptr, size, fault == WRITE_FAIL && count ? count - 1 : count, file);
}
static int test_fclose(FILE *file) {
    closes++;
    int result = fclose(file);
    return fault == CLOSE_FAIL ? EOF : result;
}

#define fopen test_fopen
#define fread test_fread
#define ferror test_ferror
#define fwrite test_fwrite
#define fclose test_fclose
#ifdef NAMED_STORAGE_VM_TEST
#define main vm_program_main
#include "vm.c"
#undef main
#else
#include "named-line-storage.h"
#define MEMORY_SIZE (1024 * 1024)
#endif
#undef fopen
#undef fread
#undef ferror
#undef fwrite
#undef fclose

static uint8_t memory[MEMORY_SIZE], expected[MEMORY_SIZE];
static unsigned count;
static uint32_t name_address = 0x840;

static void put_file(const uint8_t *data, size_t length) {
    FILE *file = fopen("memo.txt", "wb");
    assert(file != NULL);
    assert(fwrite(data, 1, length, file) == length);
    assert(fclose(file) == 0);
}

static void check_file(const uint8_t *data, size_t length) {
    uint8_t actual[129];
    FILE *file = fopen("memo.txt", "rb");
    assert(file != NULL);
    size_t n = fread(actual, 1, sizeof(actual), file);
    assert(!ferror(file) && feof(file));
    assert(fclose(file) == 0);
    assert(n == length && memcmp(actual, data, length) == 0);
}

static void call(unsigned syscall, uint32_t address, uint32_t result) {
    opens = opened = closes = 0;
#ifdef NAMED_STORAGE_VM_TEST
    static VM vm;
    init_vm(&vm);
    memcpy(vm.memory, memory, MEMORY_SIZE);
    for (unsigned i = 1; i < 8; i++) vm.regs[i] = 0xA0 + i;
    vm.regs[1] = name_address;
    vm.is_child = count % 2 != 0;
    vm.regs[0] = address;
    vm.sp = MEMORY_SIZE - 16;
    vm.zero_flag = count % 2 != 0;
    /* Fetch from a location outside the tested buffer, then restore its bytes. */
    uint32_t code_address = 0x200;
    uint32_t original = read_u32_be(vm.memory, code_address);
    write_inst(&vm, code_address, 0x60000000 | syscall);
    vm.pc = code_address;
    uint32_t inst;
    assert(fetch(&vm, &inst));
    write_u32_be(vm.memory, code_address, original);
    execute(&vm, decode(inst));
    assert(vm.regs[0] == result);
    assert(vm.regs[1] == name_address);
    for (unsigned i = 2; i < 8; i++) assert(vm.regs[i] == 0xA0 + i);
    assert(vm.is_child == (count % 2 != 0));
    assert(vm.zero_flag == (count % 2 != 0));
    assert(vm.sp == MEMORY_SIZE - 16 && vm.pc == code_address + 4 && vm.running);
    memcpy(memory, vm.memory, MEMORY_SIZE);
#else
    assert((syscall == 9 ? save_named_line(memory, MEMORY_SIZE, address, name_address)
                        : load_named_line(memory, MEMORY_SIZE, address, name_address)) == result);
#endif
    assert(memcmp(memory, expected, MEMORY_SIZE) == 0);
    assert(closes == opened);
    count++;
}

static void save_case(const char *name, const uint8_t *data, size_t length,
                      uint32_t address, enum Fault failure, uint32_t result,
                      size_t file_length) {
    static const uint8_t old[] = "old file";
    fault = NONE;
    put_file(old, sizeof(old) - 1);
    memset(memory, 0xA5, sizeof(memory));
    if (address <= MEMORY_SIZE - 64) memcpy(memory + address, data, length);
    memcpy(memory + name_address, "memo.txt", 9);
    memcpy(expected, memory, sizeof(memory));
    fault = failure;
    call(9, address, result);
    if (file_length == (size_t)-1) {
        assert(opens == (failure == OPEN_FAIL ? 1u : 0u));
        check_file(old, sizeof(old) - 1);
    } else {
        check_file(data, file_length);
    }
    printf("save: %s OK\n", name);
}

static void load_case(const char *name, const uint8_t *data, size_t length,
                      uint32_t address, enum Fault failure, uint32_t result) {
    fault = NONE;
    put_file(data, length);
    memset(memory, 0xA5, sizeof(memory));
    memcpy(memory + name_address, "memo.txt", 9);
    memcpy(expected, memory, sizeof(memory));
    if (result == 0) {
        memcpy(expected + address, data, length);
        expected[address + length] = 0;
    }
    fault = failure;
    call(10, address, result);
    if (address > MEMORY_SIZE - 64) assert(opens == 0);
    check_file(data, length);
    printf("load: %s OK\n", name);
}

static void name_case(const char *label, const uint8_t *name, size_t length,
                      uint32_t pointer, bool valid, bool saving, bool overlap) {
    fault = NONE;
    name_address = pointer;
    memset(memory, 0xA5, sizeof(memory));
    uint32_t body = overlap ? pointer : 0x900;
    memcpy(memory + 0x900, "hello", 6);
    if (pointer <= MEMORY_SIZE - 32) memcpy(memory + pointer, name, length);
    char path[32];
    if (valid) {
        memcpy(path, name, length);
        FILE *f = fopen(path, "wb"); assert(f);
        assert(fwrite("hello", 1, 5, f) == 5 && fclose(f) == 0);
    }
    memcpy(expected, memory, sizeof(memory));
    if (valid && !saving) { memcpy(expected + body, "hello", 5); expected[body + 5] = 0; }
    call(saving ? 9 : 10, body, valid ? 0 : 1);
    assert(opens == (valid ? 1u : 0u));
    if (valid) {
        FILE *f = fopen(path, "rb"); assert(f);
        uint8_t actual[64]; size_t size = fread(actual, 1, sizeof(actual), f);
        const uint8_t *want = overlap && saving ? name : (const uint8_t *)"hello";
        size_t want_size = strlen((const char *)want);
        assert(size == want_size && memcmp(actual, want, size) == 0);
        assert(fclose(f) == 0 && remove(path) == 0);
    }
    printf("name: %s syscall=%u OK\n", label, saving ? 9u : 10u);
    name_address = 0x840;
}

int main(void) {
    char directory[] = "/tmp/handmade-named-storage-XXXXXX";
    assert(mkdtemp(directory) != NULL);
    assert(chdir(directory) == 0);
    uint8_t max[64], over[65], huge[128];
    memset(max, 'x', 63); max[63] = 0;
    memset(over, 'y', sizeof(over));
    memset(huge, 'z', sizeof(huge));
    const uint8_t normal[] = "hello";
    const uint8_t nul[] = {'a', 0, 'b', '\n'};
    const uint8_t utf8[] = {0xE3, 0x81, 0x82, 0xFF, 0};
    const size_t unchanged = (size_t)-1;
    save_case("normal", normal, sizeof(normal), 0x600, NONE, 0, 5);
    save_case("empty truncates", (const uint8_t *)"", 1, 0x600, NONE, 0, 0);
    save_case("63 bytes", max, sizeof(max), 0x600, NONE, 0, 63);
    save_case("first NUL only", nul, sizeof(nul), 0x600, NONE, 0, 1);
    save_case("UTF-8 and raw byte", utf8, sizeof(utf8), 0x600, NONE, 0, 4);
    save_case("no terminator", over, 64, 0x600, NONE, 1, unchanged);
    save_case("CR rejected", (const uint8_t *)"a\rb", 4, 0x600, NONE, 1, unchanged);
    save_case("LF rejected", (const uint8_t *)"a\nb", 4, 0x600, NONE, 1, unchanged);
    save_case("address zero", normal, sizeof(normal), 0, NONE, 0, 5);
    save_case("last valid buffer", max, sizeof(max), MEMORY_SIZE - 64, NONE, 0, 63);
    uint32_t invalid[] = {MEMORY_SIZE - 63, MEMORY_SIZE - 1, MEMORY_SIZE, UINT32_MAX};
    for (size_t i = 0; i < sizeof(invalid) / sizeof(invalid[0]); i++) {
        save_case("invalid address", normal, sizeof(normal), invalid[i], NONE, 1, unchanged);
    }
    save_case("open failure", normal, sizeof(normal), 0x600, OPEN_FAIL, 1, unchanged);
    save_case("partial write", normal, sizeof(normal), 0x600, WRITE_FAIL, 1, 4);
    save_case("close failure", normal, sizeof(normal), 0x600, CLOSE_FAIL, 1, 5);
    save_case("empty close failure", (const uint8_t *)"", 1, 0x600, CLOSE_FAIL, 1, 0);

    load_case("normal shorter replacement", normal, 5, 0x600, NONE, 0);
    load_case("empty clears", normal, 0, 0x600, NONE, 0);
    load_case("63 bytes", max, 63, 0x600, NONE, 0);
    load_case("64 rejected", over, 64, 0x600, NONE, 1);
    load_case("large rejected", huge, sizeof(huge), 0x600, NONE, 1);
    load_case("NUL rejected", nul, 3, 0x600, NONE, 1);
    load_case("CR rejected", (const uint8_t *)"a\rb", 3, 0x600, NONE, 1);
    load_case("LF rejected", (const uint8_t *)"a\nb", 3, 0x600, NONE, 1);
    load_case("UTF-8 and raw byte", utf8, 4, 0x600, NONE, 0);
    load_case("address zero", normal, 5, 0, NONE, 0);
    load_case("last valid buffer", max, 63, MEMORY_SIZE - 64, NONE, 0);
    for (size_t i = 0; i < sizeof(invalid) / sizeof(invalid[0]); i++) {
        load_case("invalid address", normal, 5, invalid[i], NONE, 1);
    }
    load_case("open failure", normal, 5, 0x600, OPEN_FAIL, 1);
    load_case("read failure", normal, 5, 0x600, READ_FAIL, 1);
    load_case("close failure", normal, 5, 0x600, CLOSE_FAIL, 1);
    load_case("empty close failure", normal, 0, 0x600, CLOSE_FAIL, 1);
    fault = NONE;
    assert(remove("memo.txt") == 0);
    memset(memory, 0xA5, sizeof(memory));
    memcpy(memory + name_address, "memo.txt", 9);
    memcpy(expected, memory, sizeof(memory));
    call(10, 0x600, 1);
    puts("load: missing file OK");
    uint8_t names[33];
    for (unsigned saving = 0; saving < 2; saving++) {
        name_case("empty", (const uint8_t *)"", 1, 0x840, false, saving, false);
        name_case("one byte", (const uint8_t *)"a", 2, 0x840, true, saving, false);
        memset(names, 'x', 31); names[31] = 0;
        name_case("31 bytes", names, 32, 0x840, true, saving, false);
        memset(names, 'x', 32); names[32] = 0;
        name_case("32 bytes", names, 33, 0x840, false, saving, false);
        name_case("no NUL", names, 32, 0x840, false, saving, false);
        name_case("allowed punctuation", (const uint8_t *)"A0.z_-", 7, 0x840, true, saving, false);
        name_case("name at zero", (const uint8_t *)"a", 2, 0, true, saving, false);
        name_case("last full name region", (const uint8_t *)"a", 2, MEMORY_SIZE - 32, true, saving, false);
        uint32_t bad_names[] = {MEMORY_SIZE-31, MEMORY_SIZE-1, MEMORY_SIZE, UINT32_MAX};
        for (size_t i = 0; i < sizeof(bad_names)/sizeof(bad_names[0]); i++)
            name_case("invalid name address", (const uint8_t *)"a", 2, bad_names[i], false, saving, false);
        name_case("overlapping name and body", (const uint8_t *)"a", 2, 0x900, true, saving, true);
        const uint8_t chars[] = {'a','z','A','Z','0','9','.', '_','-', '/', '\\', ' ', '\t', '\r', '\n', '"', '\'', ':', '?', 127, 128, 255};
        for (size_t i = 0; i < sizeof(chars); i++) {
            uint8_t ch = chars[i];
            bool alnum = (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9');
            uint8_t first[] = {ch, 'x', 0}, later[] = {'x', ch, 0};
            name_case("first byte grammar", first, 3, 0x840, alnum, saving, false);
            name_case("later byte grammar", later, 3, 0x840, alnum || ch == '.' || ch == '_' || ch == '-', saving, false);
        }
    }
#ifndef NAMED_STORAGE_VM_TEST
    for (size_t size = 0; size < 64; size++) {
        assert(save_named_line(memory, size, 0, 0) == 1);
        assert(load_named_line(memory, size, 0, 0) == 1);
    }
    puts("component: memory capacities 0..63 rejected OK (128 calls, not counted as cases)");
#endif
    assert(chdir("/") == 0);
    assert(rmdir(directory) == 0);
#ifdef NAMED_STORAGE_VM_TEST
    printf("named-line-storage VM syscall: %u cases passed\n", count);
#else
    printf("named-line-storage component: %u cases passed\n", count);
#endif
    return 0;
}
