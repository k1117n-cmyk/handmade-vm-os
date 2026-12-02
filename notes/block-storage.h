#ifndef BLOCK_STORAGE_H
#define BLOCK_STORAGE_H
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

enum { BLOCK_BYTES = 512, DISK_BLOCKS = 16, DISK_BYTES = 8192 };

static inline bool block_range(size_t size, uint32_t address, uint32_t block) {
    return block < DISK_BLOCKS && address <= size && BLOCK_BYTES <= size - address;
}
static inline bool block_position(FILE *file, uint32_t block) {
    return fseek(file, 0, SEEK_END) == 0 && ftell(file) == DISK_BYTES &&
           fseek(file, (long)block * BLOCK_BYTES, SEEK_SET) == 0;
}
static inline uint32_t read_block(uint8_t *memory, size_t size,
                                  uint32_t address, uint32_t block) {
    uint8_t bytes[BLOCK_BYTES];
    if (!block_range(size, address, block)) return 1;
    FILE *file = fopen("disk.img", "rb");
    if (file == NULL) return 1;
    bool valid = block_position(file, block);
    if (valid) valid = fread(bytes, 1, sizeof(bytes), file) == sizeof(bytes) && !ferror(file);
    if (fclose(file) != 0) valid = false;
    if (!valid) return 1;
    memcpy(memory + address, bytes, sizeof(bytes));
    return 0;
}
static inline uint32_t write_block(const uint8_t *memory, size_t size,
                                   uint32_t address, uint32_t block) {
    uint8_t bytes[BLOCK_BYTES];
    if (!block_range(size, address, block)) return 1;
    memcpy(bytes, memory + address, sizeof(bytes));
    FILE *file = fopen("disk.img", "r+b");
    if (file == NULL) return 1;
    bool valid = block_position(file, block);
    if (valid) valid = fwrite(bytes, 1, sizeof(bytes), file) == sizeof(bytes) && !ferror(file);
    if (fclose(file) != 0) valid = false;
    return valid ? 0 : 1;
}
#endif
