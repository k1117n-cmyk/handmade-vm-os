; Storage connection probe only: initialized by test harness, not interactive.
 JUMP storage_dispatch
storage_done:
 HALT
.include "../programs/parts/disk-editor-storage.asm"
.align 4
.include "../programs/parts/disk-editor-core.asm"
.include "../programs/parts/disk-editor-helpers.asm"
.align 4
.include "../programs/parts/fs-mount.asm"
.include "../programs/parts/fs-file-ops.asm"
.include "../programs/parts/fs-name-tables.asm"
