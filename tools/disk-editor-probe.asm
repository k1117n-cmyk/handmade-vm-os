; Component image, not an interactive editor. Execution stops before routines.
 HALT
.include "../programs/parts/disk-editor-core.asm"
.include "../programs/parts/disk-editor-helpers.asm"
.align 4
.include "../programs/parts/fs-mount.asm"
.include "../programs/parts/fs-file-ops.asm"
.include "../programs/parts/fs-name-tables.asm"
