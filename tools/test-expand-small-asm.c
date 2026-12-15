/* Test-only expansion reader; the public assembler CLI remains unchanged. */
#include "small-asm-source.h"

int main(int argc, char **argv) {
    if (argc != 2) return 1;
    AsmSource source;
    if (!asm_source_open(&source, argv[1])) return 1;
    int byte, failed = 0;
    while ((byte = fgetc(source.text)) != EOF) {
        if (fputc(byte, stdout) == EOF) { failed = 1; break; }
    }
    failed |= ferror(source.text) || fflush(stdout) != 0;
    asm_source_destroy(&source);
    return failed ? 1 : 0;
}
