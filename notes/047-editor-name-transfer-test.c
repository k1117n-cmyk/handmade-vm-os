/* Component first; then build with -DTRANSFER_VM_TEST after VM integration. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include <assert.h>
#include <stdint.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

enum Fault { NONE, OPEN_FAIL, READ_FAIL, PROBE_FAIL, CLOSE_FAIL, ALLOC_FAIL };
static enum Fault fault;
static unsigned opens, opened, closes;
static bool probed;
static const char *expected_path = "programs/argument-editor.bin";
static FILE *test_fopen(const char *path, const char *mode) {
    assert(strcmp(path, expected_path) == 0 && strcmp(mode, "rb") == 0);
    opens++;
    FILE *f = fault == OPEN_FAIL ? NULL : fopen(path, mode);
    if (f) opened++;
    return f;
}
static size_t test_fread(void *p, size_t size, size_t count, FILE *f) {
    return fread(p, size, fault == READ_FAIL ? 1 : count, f);
}
static int test_fgetc(FILE *f) { probed = true; return fault == PROBE_FAIL ? EOF : fgetc(f); }
static int test_ferror(FILE *f) { return fault == READ_FAIL || (fault == PROBE_FAIL && probed) || ferror(f); }
static int test_fclose(FILE *f) { closes++; int r = fclose(f); return fault == CLOSE_FAIL ? EOF : r; }
#ifdef TRANSFER_VM_TEST
static unsigned allocations, frees;
static void *test_malloc(size_t size) {
    if (fault == ALLOC_FAIL) return NULL;
    void *p = malloc(size);
    if (p) allocations++;
    return p;
}
static void test_free(void *p);
#endif
#define fopen test_fopen
#define fread test_fread
#define fgetc test_fgetc
#define ferror test_ferror
#define fclose test_fclose
#ifdef TRANSFER_VM_TEST
#define malloc test_malloc
#define free test_free
#define main vm_program_main
#include "vm.c"
#undef main
#undef malloc
#undef free
#else
#define MEMORY_SIZE (1024 * 1024)
#include "program-launch.h"
#endif
#undef fopen
#undef fread
#undef fgetc
#undef ferror
#undef fclose

static unsigned loader_count, name_count;
static uint8_t data[MEMORY_SIZE + 1], memory[MEMORY_SIZE], before[MEMORY_SIZE];
static void put_file(const uint8_t *bytes, size_t length) {
    FILE *f = fopen(expected_path, "wb"); assert(f);
    assert(fwrite(bytes, 1, length, f) == length && fclose(f) == 0);
}
static void loader_case(const char *name, size_t length, enum Fault failure, bool expected) {
    put_file(data, length);
    memset(memory, 0xA5, sizeof(memory));
    fault = failure; opens = opened = closes = 0; probed = false;
    assert(load_argument_editor(memory, sizeof(memory)) == expected);
    assert(opens == 1 && closes == opened);
    if (failure == PROBE_FAIL) assert(probed);
    for (size_t i = EDITOR_STARTUP_NAME; i < sizeof(memory); i++) assert(memory[i] == 0xA5);
    if (expected) assert(memcmp(memory, data, length) == 0);
    printf("transfer loader: %s OK\n", name); loader_count++;
}
static void name_case(const char *name, const uint8_t *value, size_t length,
                      size_t capacity, uint32_t address, bool expected) {
    memset(memory, 0xA5, sizeof(memory));
    if (capacity >= 32 && address <= capacity - 32) memcpy(memory + address, value, length);
    memcpy(before, memory, sizeof(memory));
    char copy[32], original[32]; memset(copy, 0xCC, sizeof(copy)); memcpy(original, copy, 32);
    opens = opened = closes = 0;
    assert(copy_editor_name(memory, capacity, address, copy) == expected);
    assert(memcmp(memory, before, sizeof(memory)) == 0 && opens == 0);
    if (expected) {
        assert(strcmp(copy, (const char *)value) == 0);
        for (size_t i = strlen(copy); i < sizeof(copy); i++) assert(copy[i] == 0);
    } else assert(memcmp(copy, original, 32) == 0);
    printf("transfer name: %s OK\n", name); name_count++;
}
#ifdef TRANSFER_VM_TEST
static VM parent, expected_parent, released;
static unsigned vm_count;
static void test_free(void *p) {
    if (p) { released = *(VM *)p; frees++; }
    free(p);
}
static void vm_case(const char *name, const uint8_t *bytes, size_t length,
                    enum Fault failure, bool child, uint32_t number,
                    uint32_t address, const char *argument, uint32_t result,
                    unsigned want_opens, unsigned want_allocations, bool initial_state) {
    put_file(bytes, length);
    init_vm(&parent);
    memset(parent.memory, 0xA5, sizeof(parent.memory));
    for (unsigned i = 0; i < REGISTER_COUNT; i++) parent.regs[i] = 0xB0 + i;
    parent.pc = 0x200; parent.sp = MEMORY_SIZE - 32;
    parent.zero_flag = vm_count % 2 != 0; parent.is_child = child;
    if (address <= MEMORY_SIZE - 32) {
        memset(parent.memory + address, 0, 32);
        size_t size = strlen(argument);
        memcpy(parent.memory + address, argument, size < 32 ? size + 1 : 32);
    }
    parent.regs[0] = address;
    write_inst(&parent, parent.pc, 0x60000000 | number);
    expected_parent = parent;
    expected_parent.pc += 4; expected_parent.regs[0] = result;
    fault = failure; opens = opened = closes = allocations = frees = 0; probed = false;
    uint32_t inst; assert(fetch(&parent, &inst)); execute(&parent, decode(inst));
    assert(parent.pc == expected_parent.pc && parent.sp == expected_parent.sp);
    assert(parent.running && parent.is_child == child && parent.zero_flag == expected_parent.zero_flag);
    assert(memcmp(parent.regs, expected_parent.regs, sizeof(parent.regs)) == 0);
    assert(memcmp(parent.memory, expected_parent.memory, MEMORY_SIZE) == 0);
    assert(opens == want_opens && allocations == want_allocations);
    assert(opened == closes && allocations == frees);
    if (initial_state) {
        assert(released.pc == 4 && !released.running && released.is_child);
        assert(released.sp == MEMORY_SIZE && !released.zero_flag);
        assert(released.regs[0] == EDITOR_STARTUP_NAME);
        for (unsigned i = 1; i < REGISTER_COUNT; i++) assert(released.regs[i] == 0);
        memset(before, 0, sizeof(before)); memcpy(before, bytes, length);
        memcpy(before + EDITOR_STARTUP_NAME, argument, strlen(argument));
        assert(memcmp(released.memory, before, MEMORY_SIZE) == 0);
    } else if (frees && result == 1 && (failure != NONE || length < 4 || length > EDITOR_STARTUP_NAME)) {
        /* Failed load never executes a byte and never installs an argument. */
        assert(released.running && released.pc == 0 && released.regs[0] == 0);
        for (unsigned i = 0; i < 32; i++) assert(released.memory[EDITOR_STARTUP_NAME + i] == 0);
    }
    printf("transfer VM: %s OK\n", name); vm_count++;
}
#define NORMAL(name, bytes, length, fail, result) \
    vm_case(name, bytes, length, fail, false, 11, 0x840, "memo.txt", result, \
            fail == ALLOC_FAIL ? 0 : 1, fail == ALLOC_FAIL ? 0 : 1, false)
#endif
int main(void) {
    char directory[] = "/tmp/handmade-transfer-XXXXXX";
    assert(mkdtemp(directory) && chdir(directory) == 0 && mkdir("programs", 0700) == 0);
    memset(data, 0xA5, sizeof(data)); data[0] = 1; data[1] = data[2] = data[3] = 0;
    fault = NONE; opens = opened = closes = 0;
    assert(!load_argument_editor(memory, sizeof(memory)) && opens == 1 && opened == 0 && closes == 0);
    puts("transfer loader: missing file OK"); loader_count++;
    for (size_t i = 0; i < 4; i++) loader_case("short file", i, NONE, false);
    loader_case("4 bytes", 4, NONE, true);
    loader_case("image limit minus 1", EDITOR_STARTUP_NAME - 1, NONE, true);
    loader_case("image limit", EDITOR_STARTUP_NAME, NONE, true);
    loader_case("image limit plus 1", EDITOR_STARTUP_NAME + 1, NONE, false);
    loader_case("full memory rejected", MEMORY_SIZE, NONE, false);
    loader_case("open failure", 4, OPEN_FAIL, false);
    loader_case("read failure", 4, READ_FAIL, false);
    loader_case("close failure", 4, CLOSE_FAIL, false);
    loader_case("probe failure", EDITOR_STARTUP_NAME, PROBE_FAIL, false);
    fault = NONE;
    for (unsigned i = 0; i < 2; i++) {
        expected_path = i ? "programs/editor.bin" : "programs/run-child.bin";
        put_file(data, MEMORY_SIZE);
        assert((i ? load_editor_program(memory, sizeof(memory)) : load_child_program(memory, sizeof(memory))));
        printf("transfer loader: old fixed path %s/full capacity OK\n", expected_path); loader_count++;
    }
    expected_path = "programs/argument-editor.bin";
    name_case("empty", (const uint8_t *)"", 1, MEMORY_SIZE, 0x840, true);
    name_case("one", (const uint8_t *)"a", 2, MEMORY_SIZE, 0x840, true);
    name_case("punctuation", (const uint8_t *)"A0.z_-", 7, MEMORY_SIZE, 0x840, true);
    uint8_t name[33]; memset(name, 'a', 31); name[31] = 0;
    name_case("31", name, 32, MEMORY_SIZE, 0x840, true);
    memset(name, 'a', 32); name[32] = 0;
    name_case("32", name, 33, MEMORY_SIZE, 0x840, false);
    name_case("unterminated", name, 32, MEMORY_SIZE, 0x840, false);
    name_case("address zero", (const uint8_t *)"a", 2, MEMORY_SIZE, 0, true);
    name_case("last full region", (const uint8_t *)"a", 2, MEMORY_SIZE, MEMORY_SIZE - 32, true);
    uint32_t bad[] = {MEMORY_SIZE-31, MEMORY_SIZE-1, MEMORY_SIZE, UINT32_MAX};
    for (size_t i = 0; i < sizeof(bad)/sizeof(bad[0]); i++)
        name_case("address rejected", (const uint8_t *)"a", 2, MEMORY_SIZE, bad[i], false);
    for (size_t i = 0; i < 32; i++) name_case("small capacity", (const uint8_t *)"", 1, i, 0, false);
    const uint8_t chars[] = {'a','z','A','Z','0','9','.','_','-','/','\\',' ','\t','\r','\n','"','\'',':','?',127,128,255};
    for (size_t i = 0; i < sizeof(chars); i++) {
        uint8_t c = chars[i], first[] = {c,'x',0}, later[] = {'x',c,0};
        bool alnum = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9');
        name_case("first grammar", first, 3, MEMORY_SIZE, 0x840, alnum);
        name_case("later grammar", later, 3, MEMORY_SIZE, 0x840, alnum || c == '.' || c == '_' || c == '-');
    }
    printf("transfer loader: %u cases passed\ntransfer name: %u cases passed\n", loader_count, name_count);
#ifdef TRANSFER_VM_TEST
    const uint8_t halt[] = {1,0,0,0}, unknown[] = {255,0,0,0}, ret[] = {2,0,0,0};
    const uint8_t clobber[] = {0x40,0x10,6,0, 0x40,0,0,66, 0x31,0x10,0,0, 0x70,0,0,0, 0x24,0,0,0, 1,0,0,0};
    for (unsigned i = 0; i < 4; i++) {
        const char *args[] = {"", "a", "memo.txt", "abcdefghijklmnopqrstuvwxyz12345"};
        vm_case("initial state and copied argument", halt, 4, NONE, false, 11, 0x840, args[i], 0, 1, 1, true);
    }
    vm_case("last source region", halt, 4, NONE, false, 11, MEMORY_SIZE-32, "a", 0, 1, 1, true);
    vm_case("source zero", halt, 4, NONE, false, 11, 0, "a", 0, 1, 1, true);
    vm_case("maximum image and separate argument", data, EDITOR_STARTUP_NAME, NONE, false, 11, 0x840, "memo.txt", 0, 1, 1, true);
    for (unsigned i = 0; i < sizeof(bad)/sizeof(bad[0]); i++)
        vm_case("invalid source no allocation", halt, 4, NONE, false, 11, bad[i], "a", 1, 0, 0, false);
    const char *invalid_names[] = {".x", "a/b", "a b", "a\tb", "\"a\"", "abcdefghijklmnopqrstuvwxyz123456", "\xFF"};
    for (unsigned i = 0; i < sizeof(invalid_names)/sizeof(invalid_names[0]); i++)
        vm_case("invalid name no allocation", halt, 4, NONE, false, 11, 0x840, invalid_names[i], 1, 0, 0, false);
    for (uint32_t n = 6; n <= 11; n++) {
        if (n != 6 && n != 8 && n != 11) continue;
        vm_case("child launch rejected before allocation", halt, 4, NONE, true, n, UINT32_MAX, "", 1, 0, 0, false);
    }
    NORMAL("allocation failure", halt, 4, ALLOC_FAIL, 1);
    NORMAL("open failure", halt, 4, OPEN_FAIL, 1);
    NORMAL("read failure", halt, 4, READ_FAIL, 1);
    NORMAL("close failure", halt, 4, CLOSE_FAIL, 1);
    NORMAL("probe failure", data, EDITOR_STARTUP_NAME, PROBE_FAIL, 1);
    for (size_t i = 0; i < 4; i++) NORMAL("short file", halt, i, NONE, 1);
    NORMAL("oversize", data, EDITOR_STARTUP_NAME+1, NONE, 1);
    NORMAL("invalid instruction", unknown, sizeof(unknown), NONE, 1);
    NORMAL("stack underflow", ret, sizeof(ret), NONE, 1);
    NORMAL("clobber child state only", clobber, sizeof(clobber), NONE, 0);
    vm_case("fresh child after clobber", halt, 4, NONE, false, 11, 0x840, "new.txt", 0, 1, 1, true);
    assert(remove(expected_path) == 0);
    init_vm(&parent); parent.regs[0] = 0x840;
    memcpy(parent.memory + 0x840, "memo.txt", 9);
    fault = NONE; opens = opened = closes = allocations = frees = 0;
    execute(&parent, decode(0x6000000B));
    assert(parent.regs[0] == 1 && opens == 1 && opened == 0 && allocations == 1 && frees == 1);
    puts("transfer VM: missing file OK"); vm_count++;
    const uint8_t eof[] = {0x60,0,0,2,1,0,0,0};
    assert(freopen("/dev/null", "rb", stdin));
    NORMAL("EOF", eof, sizeof(eof), NONE, 1);
    printf("transfer VM: %u cases passed\n", vm_count);
#endif
    fault = NONE;
    assert(remove("programs/argument-editor.bin") == 0);
    assert(remove("programs/editor.bin") == 0 && remove("programs/run-child.bin") == 0);
    assert(rmdir("programs") == 0 && chdir("/") == 0 && rmdir(directory) == 0);
    return 0;
}
