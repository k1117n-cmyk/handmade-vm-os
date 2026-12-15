; Both connection fragments, one operation per seeded process. No interactive main.
; Classify without changing raw input; each operation exits directly to HALT.
 MOVI R1, save_word
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_dispatch
 MOVI R1, load_word
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_dispatch
 MOVI R1, classify_word_4
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_dispatch
 JUMP recovery_dispatch
storage_done:
 HALT
recovery_done:
 HALT
.align 4
.include "../programs/parts/disk-editor-storage.asm"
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
