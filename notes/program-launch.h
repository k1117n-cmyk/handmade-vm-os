#ifndef PROGRAM_LAUNCH_H
#define PROGRAM_LAUNCH_H

#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include "named-line-storage.h"

#define EDITOR_STARTUP_NAME 0xB00u
#define EDITOR_NAME_SIZE 32u

/* Validate and snapshot before allocation, loading or any parent-state change. */
static inline bool copy_editor_name(const uint8_t *memory, size_t capacity,
                                    uint32_t address, char name[EDITOR_NAME_SIZE]) {
    char copy[EDITOR_NAME_SIZE] = {0};
    if (!named_line_range(capacity, address, EDITOR_NAME_SIZE)) return false;
    if (memory[address] != 0 && !named_line_name(memory, capacity, address, copy))
        return false;
    memcpy(name, copy, sizeof(copy));
    return true;
}

static inline bool load_fixed_program(unsigned char *memory, size_t capacity,
                                      const char *path) {
    FILE *file = fopen(path, "rb");
    if (file == NULL) {
        return false;
    }

    size_t length = fread(memory, 1, capacity, file);
    bool valid = length >= 4 && !ferror(file);
    if (valid && length == capacity) {
        int extra = fgetc(file);
        valid = extra == EOF && !ferror(file);
    }
    if (fclose(file) != 0) {
        valid = false;
    }
    return valid;
}

static inline bool load_child_program(unsigned char *memory, size_t capacity) {
    return load_fixed_program(memory, capacity, "programs/run-child.bin");
}

static inline bool load_editor_program(unsigned char *memory, size_t capacity) {
    return load_fixed_program(memory, capacity, "programs/editor.bin");
}

/* Keep the argument region above the entire loaded image. */
static inline bool load_argument_editor(unsigned char *memory, size_t capacity) {
    size_t limit = capacity < EDITOR_STARTUP_NAME ? capacity : EDITOR_STARTUP_NAME;
    return load_fixed_program(memory, limit, "programs/argument-editor.bin");
}

#endif
