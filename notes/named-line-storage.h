#ifndef HANDMADE_NAMED_LINE_STORAGE_H
#define HANDMADE_NAMED_LINE_STORAGE_H

#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

static inline bool named_line_range(size_t size, uint32_t address, size_t width) {
    return size >= width && address <= size - width;
}

static inline bool named_line_alnum(uint8_t ch) {
    return (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') ||
           (ch >= '0' && ch <= '9');
}

/* Snapshot the name before any file operation or overlapping destination write. */
static inline bool named_line_name(const uint8_t *memory, size_t size,
                                   uint32_t address, char name[32]) {
    if (!named_line_range(size, address, 32) ||
        !named_line_alnum(memory[address])) return false;
    for (size_t i = 0; i < 32; i++) {
        uint8_t ch = memory[address + i];
        name[i] = (char)ch;
        if (ch == 0) return true;
        if (!named_line_alnum(ch) && ch != '.' && ch != '_' && ch != '-')
            return false;
    }
    return false;
}

static inline uint32_t save_named_line(const uint8_t *memory, size_t size,
                                      uint32_t body, uint32_t name_address) {
    char name[32];
    if (!named_line_range(size, body, 64) ||
        !named_line_name(memory, size, name_address, name)) return 1;
    size_t length = 0;
    while (length < 64 && memory[body + length] != 0) {
        if (memory[body + length] == '\r' || memory[body + length] == '\n')
            return 1;
        length++;
    }
    if (length == 64) return 1;
    FILE *file = fopen(name, "wb");
    if (file == NULL) return 1;
    size_t written = fwrite(memory + body, 1, length, file);
    int closed = fclose(file);
    return written == length && closed == 0 ? 0 : 1;
}

static inline uint32_t load_named_line(uint8_t *memory, size_t size,
                                      uint32_t body, uint32_t name_address) {
    char name[32];
    if (!named_line_range(size, body, 64) ||
        !named_line_name(memory, size, name_address, name)) return 1;
    FILE *file = fopen(name, "rb");
    if (file == NULL) return 1;
    uint8_t content[64];
    size_t length = fread(content, 1, sizeof(content), file);
    bool valid = length < sizeof(content) && !ferror(file) && feof(file);
    if (fclose(file) != 0) valid = false;
    if (!valid) return 1;
    for (size_t i = 0; i < length; i++) {
        if (content[i] == 0 || content[i] == '\r' || content[i] == '\n')
            return 1;
    }
    memcpy(memory + body, content, length);
    memory[body + length] = 0;
    return 0;
}

#endif
