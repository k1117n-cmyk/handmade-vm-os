#include <stdio.h>

static int create_disk_image(const char *path) {
    const unsigned char zeros[8192] = {0};
    FILE *file = fopen(path, "wbx");
    if (file == NULL) return 1;
    int valid = fwrite(zeros, 1, sizeof(zeros), file) == sizeof(zeros) && !ferror(file);
    if (fclose(file) != 0) valid = 0;
    return valid ? 0 : 1;
}
int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Usage: create-disk-image PATH\n");
        return 1;
    }
    if (create_disk_image(argv[1]) != 0) {
        fprintf(stderr, "Create failed.\n");
        return 1;
    }
    printf("Created disk image: %s (8192 bytes)\n", argv[1]);
    return 0;
}
