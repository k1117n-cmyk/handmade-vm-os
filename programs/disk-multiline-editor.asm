; Day 53 interactive entry. D2/D4/D5 contracts; no host-file fallback.
; Main-level control uses JUMP so nested FS calls keep at most three frames.
    CALLI initialize_editor
command_loop:
    MOVI R0, prompt_text
    SYSCALL 1
    CALLI read_line
    MOVI R2, 0x50C1
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    INC R2
    LDB R0, [R2]
    CMP R0, R3
    JNZ edit_failed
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
    MOVI R1, classify_word_3
    CALLI storage_matches_command
    MOVI R3, 0
    CMP R0, R3
    JZ recovery_dispatch
    MOVI R1, classify_word_5
    CALLI storage_matches_command
    MOVI R3, 0
    CMP R0, R3
    JZ recovery_dispatch
    MOVI R1, classify_word_6
    CALLI storage_matches_command
    MOVI R3, 0
    CMP R0, R3
    JZ recovery_dispatch
    MOVI R1, classify_word_7
    CALLI storage_matches_command
    MOVI R3, 0
    CMP R0, R3
    JZ recovery_dispatch
    CALLI clear_confirmation
    CALLI split_line
    MOVI R2, insert_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_insert
    MOVI R2, replace_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_replace
    MOVI R2, delete_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_delete
    MOVI R2, show_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_show
    MOVI R2, help_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_help
    MOVI R2, quit_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ dispatch_quit
    MOVI R0, unknown_text
    JUMP print_notice
dispatch_insert:
    MOVI R7, 0
    JUMP dispatch_write
dispatch_replace:
    MOVI R7, 1
dispatch_write:
    CALLI parse_number
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    ; Preserve the parsed number in R5 (prepare_line preserves R5/R7).
    MOVI R5, 1
save_number:
    CMP R5, R1
    JZ body_start
    INC R5
    JUMP save_number
body_start:
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JZ body_ready
    INC R6
body_ready:
    CALLI prepare_line
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    MOVI R6, 1
restore_number:
    CMP R6, R5
    JZ apply_edit
    INC R6
    JUMP restore_number
dispatch_delete:
    MOVI R7, 2
    CALLI parse_number
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    CALLI only_spaces
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    MOVI R6, 1
delete_number:
    CMP R6, R1
    JZ apply_edit
    INC R6
    JUMP delete_number
apply_edit:
    CALLI edit_line
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    JUMP command_loop

dispatch_show:
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JZ show_all
    CALLI parse_number
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    CALLI only_spaces
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    MOVI R2, 0x50c0
    LDB R3, [R2]
    INC R3
    MOVI R4, 1
show_check_number:
    CMP R4, R3
    JZ edit_failed
    CMP R4, R1
    JZ show_one
    INC R4
    JUMP show_check_number
show_one:
    CALLI print_row
    JUMP command_loop
show_all:
    MOVI R2, 0x50c0
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JZ show_empty
    MOVI R1, 1
show_next:
    CALLI print_row
    INC R1
    MOVI R2, 0x50c0
    LDB R3, [R2]
    INC R3
    CMP R1, R3
    JNZ show_next
    JUMP command_loop
show_empty:
    MOVI R0, empty_text
    JUMP print_notice
dispatch_help:
    CALLI only_spaces
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    MOVI R0, help_text
    SYSCALL 1
    MOVI R0, help_tail
    SYSCALL 1
    MOVI R0, help_recovery
    SYSCALL 1
    MOVI R0, help_recovery_tail
    SYSCALL 1
    MOVI R0, help_quit
    JUMP print_notice
dispatch_quit:
    CALLI only_spaces
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    MOVI R0, goodbye_text
    SYSCALL 1
    HALT
edit_failed:
    CALLI clear_confirmation
    MOVI R0, failed_text
print_notice:
    SYSCALL 1
    JUMP command_loop

storage_done:
recovery_done:
    JUMP command_loop
.align 4
.include "parts/disk-editor-storage.asm"
.align 4
.include "parts/disk-editor-recovery.asm"
.align 4
.include "parts/disk-editor-core.asm"
.align 4
.include "parts/disk-editor-helpers.asm"
.align 4
.include "parts/fs-mount.asm"
.align 4
.include "parts/fs-file-ops.asm"
.align 4
.include "parts/fs-name-tables.asm"
