#ifndef HANDMADE_NAMED_BYTE_STORAGE_H
#define HANDMADE_NAMED_BYTE_STORAGE_H

#include "named-line-storage.h"

#define NAMED_BYTE_LIMIT 512u

static inline bool named_byte_range(size_t size, uint32_t address, uint32_t width) {
    return width <= NAMED_BYTE_LIMIT && address <= size && width <= size - address;
}

static inline uint32_t save_named_bytes(const uint8_t *memory, size_t size,
                                       uint32_t body, uint32_t name_address,
                                       uint32_t length) {
    char name[32];
    uint8_t bytes[NAMED_BYTE_LIMIT];
    if (!named_byte_range(size, body, length) ||
        !named_line_name(memory, size, name_address, name)) return 1;
    if (length != 0) memcpy(bytes, memory + body, length);
    FILE *file = fopen(name, "wb");
    if (file == NULL) return 1;
    size_t written = fwrite(bytes, 1, length, file);
    bool valid = written == length && !ferror(file);
    if (fclose(file) != 0) valid = false;
    return valid ? 0 : 1;
}

/* actual is a host variable, not a pointer into VM memory; preserve it on failure. */
static inline uint32_t load_named_bytes(uint8_t *memory, size_t size,
                                       uint32_t body, uint32_t name_address,
                                       uint32_t capacity, uint32_t *actual) {
    char name[32];
    uint8_t bytes[NAMED_BYTE_LIMIT];
    if (!named_byte_range(size, body, capacity) ||
        !named_line_name(memory, size, name_address, name)) return 1;
    FILE *file = fopen(name, "rb");
    if (file == NULL) return 1;
    size_t length = fread(bytes, 1, capacity, file);
    bool valid = !ferror(file);
    if (valid && length == capacity) {
        valid = fgetc(file) == EOF && !ferror(file);
    } else if (valid) {
        valid = feof(file) != 0;
    }
    if (fclose(file) != 0) valid = false;
    if (!valid) return 1;
    if (length != 0) memcpy(memory + body, bytes, length);
    *actual = (uint32_t)length;
    return 0;
}

#endif
