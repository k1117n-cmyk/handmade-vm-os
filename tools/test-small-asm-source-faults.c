/* Test build of the actual assembler, with deterministic resource failures. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>

static const char *fault;
static unsigned long fault_at, calls, allocations, streams;
static int fired;
static FILE *failed_stream;
static int hit(const char *name) {
    if (strcmp(fault, name) != 0 || ++calls != fault_at) return 0;
    fired = 1;
    errno = EIO;
    return 1;
}
static void *test_malloc(size_t size) {
    if (hit("malloc")) return NULL;
    void *p = malloc(size);
    if (p != NULL) allocations++;
    return p;
}
static void *test_realloc(void *p, size_t size) {
    if (hit("realloc")) return NULL;
    int was_null = p == NULL;
    void *result = realloc(p, size);
    if (result != NULL && was_null) allocations++;
    return result;
}
static void test_free(void *p) {
    if (p != NULL) allocations--;
    free(p);
}
static FILE *test_tmpfile(void) {
    if (hit("tmpfile")) return NULL;
    FILE *p = tmpfile();
    if (p != NULL) streams++;
    return p;
}
static FILE *test_fopen(const char *name, const char *mode) {
    if (hit("fopen")) return NULL;
    FILE *p = fopen(name, mode);
    if (p != NULL) streams++;
    return p;
}
static int test_fclose(FILE *p) {
    int fail = hit("fclose");
    streams--;
    if (failed_stream == p) failed_stream = NULL;
    int result = fclose(p);
    return fail ? EOF : result;
}
static int test_fgetc(FILE *p) {
    if (hit("fgetc")) { failed_stream = p; return EOF; }
    return fgetc(p);
}
static char *test_fgets(char *buffer, int size, FILE *p) {
    if (hit("fgets")) { failed_stream = p; return NULL; }
    return fgets(buffer, size, p);
}
static int test_fputc(int byte, FILE *p) {
    if (hit("fputc")) { failed_stream = p; return EOF; }
    return fputc(byte, p);
}
static size_t test_fwrite(const void *p, size_t size, size_t count, FILE *stream) {
    if (hit("fwrite")) { failed_stream = stream; return 0; }
    return fwrite(p, size, count, stream);
}
static int test_ferror(FILE *p) { return failed_stream == p || ferror(p); }
static int test_fflush(FILE *p) { return hit("fflush") ? EOF : fflush(p); }
static int test_fseek(FILE *p, long offset, int origin) {
    return hit("fseek") ? -1 : fseek(p, offset, origin);
}
#define malloc test_malloc
#define realloc test_realloc
#define free test_free
#define tmpfile test_tmpfile
#define fopen test_fopen
#define fclose test_fclose
#define fgets test_fgets
#define fputc test_fputc
#define fgetc test_fgetc
#define fwrite test_fwrite
#define ferror test_ferror
#define fflush test_fflush
#define fseek test_fseek
#define main assembler_main
#include "small-asm.c"
#undef main

int main(int argc, char **argv) {
    fault = getenv("ASM_TEST_FAULT");
    if (fault == NULL) fault = "none";
    const char *ordinal = getenv("ASM_TEST_AT");
    fault_at = ordinal == NULL ? 1 : strtoul(ordinal, NULL, 10);
    int result = assembler_main(argc, argv);
    fprintf(stderr, "test-resources: fired=%d allocations=%lu streams=%lu\n",
            fired, allocations, streams);
    if (allocations != 0 || streams != 0) return 99;
    return result;
}
