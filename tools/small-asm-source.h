#ifndef SMALL_ASM_SOURCE_H
#define SMALL_ASM_SOURCE_H

#include <ctype.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <limits.h>

/* One expansion is shared by both assembler passes and by the test reader. */
#ifndef MAX_LINE_LENGTH
#define MAX_LINE_LENGTH 256
#endif
#define ASM_INCLUDE_DEPTH 16

typedef struct AsmSourceFile {
    char *path;
    char real_path[PATH_MAX];
    struct AsmSourceFile *next;
} AsmSourceFile;

typedef struct {
    const char *path;
    unsigned int line;
} AsmSourceOrigin;

typedef struct {
    FILE *text;
    AsmSourceFile *files;
    AsmSourceOrigin *origins;
    size_t count, capacity;
    const char *active[ASM_INCLUDE_DEPTH + 1];
} AsmSource;

static void asm_source_destroy(AsmSource *source) {
    if (source->text != NULL) fclose(source->text);
    while (source->files != NULL) {
        AsmSourceFile *next = source->files->next;
        free(source->files->path);
        free(source->files);
        source->files = next;
    }
    free(source->origins);
    memset(source, 0, sizeof(*source));
}

static int asm_source_error(const char *path, unsigned int line, const char *message) {
    if (line != 0) fprintf(stderr, "%s:%u: %s\n", path, line, message);
    else fprintf(stderr, "%s: %s\n", path, message);
    return 0;
}

static char *asm_source_copy(const char *text) {
    size_t length = strlen(text) + 1;
    char *copy = malloc(length);
    if (copy != NULL) memcpy(copy, text, length);
    return copy;
}

/* Include syntax does not share .string's escape transformations. */
static int asm_source_include_word(const char *p) {
    const char *word = ".include";
    size_t i = 0;
    while (word[i] != '\0' && p[i] != '\0' &&
           tolower((unsigned char)p[i]) == word[i]) i++;
    return word[i] == '\0' &&
           (p[i] == '\0' || isspace((unsigned char)p[i]) ||
            p[i] == '"' || p[i] == ';' || p[i] == '#');
}

/* 0: ordinary source line, 1: include with path, -1: invalid include. */
static int asm_source_parse_include(char *line, char **path) {
    char *p = line;
    while (*p == ' ' || *p == '\t') p++;
    if (!asm_source_include_word(p)) {
        /* Reject a label before include, without interpreting quoted colons. */
        int quoted = 0;
        for (char *q = p; *q != '\0'; q++) {
            if (quoted && *q == '\\' && q[1] != '\0') q++;
            else if (*q == '"') quoted = !quoted;
            else if (!quoted && (*q == ';' || *q == '#')) break;
            else if (!quoted && *q == ':') {
                q++;
                while (*q == ' ' || *q == '\t') q++;
                return asm_source_include_word(q) ? -1 : 0;
            }
        }
        return 0;
    }
    if (strncmp(p, ".include", 8) != 0 || (p[8] != ' ' && p[8] != '\t')) return -1;
    p += 8;
    while (*p == ' ' || *p == '\t') p++;
    if (*p++ != '"') return -1;
    char *start = p;
    while (*p != '\0' && *p != '"' && *p != '\n' && *p != '\r') p++;
    if (*p != '"' || p == start || *start == '/') return -1;
    *p++ = '\0';
    while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') p++;
    if (*p != '\0' && *p != ';' && *p != '#') return -1;
    *path = start;
    return 1;
}

static char *asm_source_relative(const char *parent, const char *child) {
    const char *slash = strrchr(parent, '/');
    size_t directory = slash == NULL ? 0 : (size_t)(slash - parent) + 1;
    size_t length = strlen(child);
    if (directory > SIZE_MAX - length - 1) return NULL;
    char *path = malloc(directory + length + 1);
    if (path != NULL) {
        memcpy(path, parent, directory);
        memcpy(path + directory, child, length + 1);
    }
    return path;
}

static int asm_source_append(AsmSource *source, const char *line,
                             const char *path, unsigned int physical_line) {
    if (source->count == source->capacity) {
        size_t capacity = source->capacity == 0 ? 128 : source->capacity * 2;
        if (capacity < source->capacity || capacity > SIZE_MAX / sizeof(*source->origins))
            return asm_source_error(path, physical_line, "source map too large");
        AsmSourceOrigin *map = realloc(source->origins, capacity * sizeof(*map));
        if (map == NULL) return asm_source_error(path, physical_line, "source map allocation failed");
        source->origins = map;
        source->capacity = capacity;
    }
    size_t length = strlen(line);
    if (fwrite(line, 1, length, source->text) != length ||
        (length == 0 || line[length - 1] != '\n' ? fputc('\n', source->text) == EOF : 0))
        return asm_source_error(path, physical_line, "temporary source write failed");
    source->origins[source->count++] = (AsmSourceOrigin){path, physical_line};
    return 1;
}

static int asm_source_read(AsmSource *source, const char *path, unsigned int depth,
                           const char *parent, unsigned int parent_line) {
    if (depth > ASM_INCLUDE_DEPTH)
        return asm_source_error(parent, parent_line, "include depth exceeds 16");
    AsmSourceFile *file = malloc(sizeof(*file));
    if (file == NULL) return asm_source_error(parent, parent_line, "source allocation failed");
    file->path = asm_source_copy(path);
    file->next = source->files;
    source->files = file;
    if (file->path == NULL) return asm_source_error(parent, parent_line, "source path allocation failed");
    if (realpath(path, file->real_path) == NULL) {
        if (depth == 0) perror(path);
        else fprintf(stderr, "%s: cannot resolve input: %s\n", path, strerror(errno));
        if (depth != 0) asm_source_error(parent, parent_line, "cannot open include");
        return 0;
    }
    for (unsigned int i = 0; i < depth; i++)
        if (strcmp(file->real_path, source->active[i]) == 0)
            return asm_source_error(parent, parent_line, "include cycle");
    source->active[depth] = file->real_path;
    FILE *input = fopen(path, "rb");
    if (input == NULL) {
        if (depth == 0) perror(path);
        else fprintf(stderr, "%s: cannot open input: %s\n", path, strerror(errno));
        if (depth != 0) asm_source_error(parent, parent_line, "cannot open include");
        return 0;
    }
    unsigned int physical_line = 0;
    int ok = 1, byte = EOF;
    while (ok) {
        char line[MAX_LINE_LENGTH];
        size_t length = 0;
        int nul = 0;
        while (length < sizeof(line) - 1 && (byte = fgetc(input)) != EOF) {
            line[length++] = (char)byte;
            if (byte == 0) nul = 1;
            if (byte == '\n') break;
        }
        if (ferror(input)) {
            if (depth == 0) perror(path);
            else fprintf(stderr, "%s: input read failed: %s\n", path, strerror(errno));
            ok = 0;
            if (depth != 0) asm_source_error(parent, parent_line, "include read failed");
            break;
        }
        if (length == 0) break;
        physical_line++;
        line[length] = '\0';
        /* Match the existing fgets(256) physical-line boundary, even at EOF. */
        if (line[length - 1] != '\n' && length == sizeof(line) - 1) {
            ok = asm_source_error(path, physical_line, "line too long");
            break;
        }
        if (nul) {
            ok = asm_source_error(path, physical_line, "NUL in source");
            break;
        }
        char syntax[MAX_LINE_LENGTH], *child = NULL;
        memcpy(syntax, line, length + 1);
        int include = asm_source_parse_include(syntax, &child);
        if (include < 0) ok = asm_source_error(path, physical_line, "invalid include directive");
        else if (include > 0) {
            char *resolved = asm_source_relative(path, child);
            if (resolved == NULL) ok = asm_source_error(path, physical_line, "include path allocation failed");
            else {
                ok = asm_source_read(source, resolved, depth + 1, path, physical_line);
                free(resolved);
            }
        } else ok = asm_source_append(source, line, file->path, physical_line);
    }
    if (fclose(input) != 0) ok = asm_source_error(path, 0, "input close failed");
    return ok;
}

static int asm_source_open(AsmSource *source, const char *path) {
    memset(source, 0, sizeof(*source));
    source->text = tmpfile();
    if (source->text == NULL) return asm_source_error(path, 0, "temporary source creation failed");
    if (!asm_source_read(source, path, 0, path, 0)) {
        asm_source_destroy(source);
        return 0;
    }
    if (fflush(source->text) != 0 || fseek(source->text, 0, SEEK_SET) != 0) {
        asm_source_error(path, 0, "temporary source flush/seek failed");
        asm_source_destroy(source);
        return 0;
    }
    return 1;
}
#endif
