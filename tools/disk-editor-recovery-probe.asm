; Recovery connection probe: one parsed operation, not interactive.
 JUMP recovery_dispatch
recovery_done:
 HALT
.align 4
.include "../programs/parts/disk-editor-recovery.asm"
.align 4
.include "../programs/parts/disk-editor-core.asm"
.align 4
.include "../programs/parts/disk-editor-helpers.asm"
.align 4
.include "../programs/parts/fs-mount.asm"
.align 4
.include "../programs/parts/fs-file-ops.asm"
.align 4
.include "../programs/parts/fs-name-tables.asm"
