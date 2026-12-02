; Day 48: direct/monitor entry only. Existing shell/editor/ABI are unchanged.
; Code/strings <=0x2000; input 0x2000; work 0x2080; count/flags 0x20C0..2;
; eight padded 64-byte rows at 0x2100..0x22FF. Maximum CALLI depth: two.
    MOVI R0, 0
    MOVI R1, 0x20C0
    STB [R1], R0
    MOVI R1, 0x2100
    MOVI R2, 0x2300
initialize_rows:
    STB [R1], R0
    INC R1
    CMP R1, R2
    JNZ initialize_rows
command_loop:
    MOVI R0, prompt_text
    SYSCALL 1
    CALLI read_line
    MOVI R2, 0x20C1
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JNZ edit_failed
    INC R2
    LDB R0, [R2]
    CMP R0, R3
    JNZ edit_failed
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
    MOVI R2, 0x20C0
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
    MOVI R2, 0x20C0
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JZ show_empty
    MOVI R1, 1
show_next:
    CALLI print_row
    INC R1
    MOVI R2, 0x20C0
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
    MOVI R0, failed_text
print_notice:
    SYSCALL 1
    JUMP command_loop

; Leaf parser: R6=number token -> R1=1..9, R6=following NUL/space,
; R0=0 valid/1 invalid. R5/R7 preserved. No writes to memory.
parse_number:
    LDB R2, [R6]
    MOVI R1, 1
    MOVI R3, 49
    MOVI R4, 58
number_digit:
    CMP R3, R4
    JZ number_bad
    CMP R2, R3
    JZ number_found
    INC R3
    INC R1
    JUMP number_digit
number_found:
    INC R6
    LDB R2, [R6]
    MOVI R3, 0
    CMP R2, R3
    JZ number_good
    MOVI R3, 32
    CMP R2, R3
    JNZ number_bad
number_good:
    MOVI R0, 0
    RET
number_bad:
    MOVI R0, 1
    RET

; Leaf suffix check. R6 advances; R1/R5/R7 preserved.
only_spaces:
    MOVI R3, 32
    MOVI R4, 0
suffix_next:
    LDB R2, [R6]
    CMP R2, R4
    JZ number_good
    CMP R2, R3
    JNZ number_bad
    INC R6
    JUMP suffix_next

; R1=valid row number. Preserve R1/R6/R7; depth two with slot_pair.
print_row:
    CALLI slot_pair
    MOVI R0, 48
    MOVI R3, 0
print_number:
    INC R0
    INC R3
    CMP R3, R1
    JNZ print_number
    SYSCALL 3
    MOVI R0, 58
    SYSCALL 3
    MOVI R0, 32
    SYSCALL 3
    MOVI R3, 0
print_body:
    LDB R0, [R2]
    CMP R0, R3
    JZ print_line_end
    SYSCALL 3
    INC R2
    JUMP print_body
print_line_end:
    MOVI R0, 10
    SYSCALL 3
    RET

; Split command token from arguments; preserve the body's bytes after its index.
split_line:
    MOVI R6, 0x2000
    MOVI R2, 32
    MOVI R3, 0
skip_leading:
    LDB R0, [R6]
    CMP R0, R2
    JNZ scan_command
    INC R6
    JUMP skip_leading
scan_command:
    CMP R0, R3
    JZ split_done
    CMP R0, R2
    JZ split_separator
    INC R6
    LDB R0, [R6]
    JUMP scan_command
split_separator:
    MOVI R0, 0
    STB [R6], R0
skip_separator:
    INC R6
    LDB R0, [R6]
    CMP R0, R2
    JZ skip_separator
split_done:
    RET

; Consume a complete LF-terminated line. CR ignored; all other bytes counted.
read_line:
    MOVI R0, 0
    MOVI R2, 0x20C1
    STB [R2], R0
    INC R2
    STB [R2], R0
    MOVI R1, 0x2000
read_loop:
    SYSCALL 2
    MOVI R2, 10
    CMP R0, R2
    JZ finish_input
    MOVI R2, 13
    CMP R0, R2
    JZ read_loop
    MOVI R2, 0
    CMP R0, R2
    JNZ input_capacity
    MOVI R2, 0x20C2
    MOVI R3, 1
    STB [R2], R3
input_capacity:
    MOVI R2, 0x207F
    CMP R1, R2
    JZ input_overflow
    STB [R1], R0
    INC R1
    JUMP read_loop
input_overflow:
    MOVI R2, 0x20C1
    MOVI R3, 1
    STB [R2], R3
    JUMP read_loop
finish_input:
    MOVI R0, 0
    STB [R1], R0
    RET

; R2=comparison string -> R0=1 equal, 0 unequal. R5/R6/R7 preserved.
compare_command:
    MOVI R1, 0x2000
    MOVI R3, 32
find_command:
    LDB R0, [R1]
    CMP R0, R3
    JNZ string_equal
    INC R1
    JUMP find_command
string_equal:
    MOVI R4, 0
compare_loop:
    LDB R0, [R1]
    LDB R3, [R2]
    CMP R0, R3
    JNZ not_equal
    CMP R0, R4
    JZ equal
    INC R1
    INC R2
    JUMP compare_loop
equal:
    MOVI R0, 1
    RET
not_equal:
    MOVI R0, 0
    RET

; BEGIN_MULTILINE_PARTS
; R1=1..9 -> R2=slot, R5=next; preserves R1/R6/R7.
slot_pair:
    MOVI R2, 0x2100
    MOVI R5, 0x2140
    MOVI R3, 1
slot_seek:
    CMP R3, R1
    JZ slot_done
    MOVI R4, 0
    MOVI R0, 64
slot_step:
    INC R2
    INC R5
    INC R4
    CMP R4, R0
    JNZ slot_step
    INC R3
    JUMP slot_seek
slot_done:
    RET

; R6=source -> R0=0/1. Inspect before clearing/copying work.
; R7 and source/rows preserved. Work unchanged on rejection.
prepare_line:
    MOVI R1, 0
prepare_seek_source:
    CMP R1, R6
    JZ prepare_scan_start
    INC R1
    JUMP prepare_seek_source
prepare_scan_start:
    MOVI R2, 0
    MOVI R3, 0
    MOVI R4, 64
prepare_scan:
    LDB R0, [R1]
    CMP R0, R3
    JZ prepare_clear_start
    INC R1
    INC R2
    CMP R2, R4
    JNZ prepare_scan
    MOVI R0, 1
    RET
prepare_clear_start:
    MOVI R1, 0x2080
    MOVI R2, 0x20C0
    MOVI R0, 0
prepare_clear:
    STB [R1], R0
    INC R1
    CMP R1, R2
    JNZ prepare_clear
    MOVI R1, 0x2080
prepare_copy:
    LDB R0, [R6]
    STB [R1], R0
    CMP R0, R3
    JZ prepare_done
    INC R1
    INC R6
    JUMP prepare_copy
prepare_done:
    MOVI R0, 0
    RET

; R6=number, R7=0 insert / 1 replace / 2 delete -> R0=0/1.
; Valid padded work is a caller precondition. R6/R7 and work preserved.
edit_line:
    MOVI R0, 0
    CMP R7, R0
    JZ edit_insert_range
    MOVI R0, 1
    CMP R7, R0
    JZ edit_existing_range
    MOVI R0, 2
    CMP R7, R0
    JNZ edit_reject
edit_existing_range:
    MOVI R4, 0x20C0
    LDB R2, [R4]
    INC R2
    JUMP edit_check_number
edit_insert_range:
    MOVI R4, 0x20C0
    LDB R2, [R4]
    MOVI R0, 8
    CMP R2, R0
    JZ edit_reject
    INC R2
    INC R2
edit_check_number:
    MOVI R1, 1
edit_number_loop:
    CMP R1, R2
    JZ edit_reject
    CMP R1, R6
    JZ edit_valid
    INC R1
    JUMP edit_number_loop
edit_valid:
    MOVI R0, 0
    CMP R7, R0
    JZ insert_start
    MOVI R0, 1
    CMP R7, R0
    JZ store_work_start
    JUMP delete_start

insert_start:
    ; n=C+1 appends without moving a row.
    MOVI R4, 0x20C0
    LDB R1, [R4]
    INC R1
    CMP R1, R6
    JZ store_work_start
    LDB R1, [R4]
insert_shift:
    CALLI slot_pair
    MOVI R3, 0
    MOVI R4, 64
insert_copy_byte:
    LDB R0, [R2]
    STB [R5], R0
    INC R2
    INC R5
    INC R3
    CMP R3, R4
    JNZ insert_copy_byte
    CMP R1, R6
    JZ store_work_start
    ; Reconstruct R1-1 using equality and INC (no assembler DEC).
    MOVI R3, 1
    MOVI R4, 0
insert_previous:
    CMP R3, R1
    JZ insert_previous_found
    INC R3
    INC R4
    JUMP insert_previous
insert_previous_found:
    MOVI R1, 0
insert_previous_assign:
    CMP R1, R4
    JZ insert_shift
    INC R1
    JUMP insert_previous_assign

store_work_start:
    MOVI R1, 1
store_find_number:
    CMP R1, R6
    JZ store_work
    INC R1
    JUMP store_find_number
store_work:
    CALLI slot_pair
    MOVI R5, 0x2080
    MOVI R4, 0x20C0
store_work_byte:
    LDB R0, [R5]
    STB [R2], R0
    INC R2
    INC R5
    CMP R5, R4
    JNZ store_work_byte
    MOVI R0, 0
    CMP R7, R0
    JNZ edit_success
    LDB R0, [R4]
    INC R0
    STB [R4], R0
    JUMP edit_success

delete_start:
    MOVI R1, 1
delete_find_number:
    CMP R1, R6
    JZ delete_shift
    INC R1
    JUMP delete_find_number
delete_shift:
    MOVI R4, 0x20C0
    LDB R0, [R4]
    CMP R1, R0
    JZ delete_clear
    CALLI slot_pair
    MOVI R3, 0
    MOVI R4, 64
delete_copy_byte:
    LDB R0, [R5]
    STB [R2], R0
    INC R2
    INC R5
    INC R3
    CMP R3, R4
    JNZ delete_copy_byte
    INC R1
    JUMP delete_shift
delete_clear:
    CALLI slot_pair
    MOVI R0, 0
    MOVI R3, 0
    MOVI R4, 64
delete_clear_byte:
    STB [R2], R0
    INC R2
    INC R3
    CMP R3, R4
    JNZ delete_clear_byte
    ; R1 is the old count. Store old count-1.
    MOVI R3, 1
    MOVI R0, 0
delete_count:
    CMP R3, R1
    JZ delete_count_store
    INC R3
    INC R0
    JUMP delete_count
delete_count_store:
    MOVI R4, 0x20C0
    STB [R4], R0
edit_success:
    MOVI R0, 0
    RET
edit_reject:
    MOVI R0, 1
    RET
; END_MULTILINE_PARTS

; BEGIN_MULTILINE_STRINGS
prompt_text: .string "Multiline> "
help_text: .string "Commands:\nhelp: show help\nshow [n]: print all lines or one line\ninsert n [text]: insert before n (end: count+1)\n"
help_tail: .string "replace n [text]: replace line n\ndelete n: delete line n\nquit: quit without saving\n"
goodbye_text: .string "Goodbye from multiline editor\n"
failed_text: .string "Edit failed.\n"
unknown_text: .string "Unknown command\n"
empty_text: .string "Empty buffer.\n"
insert_word: .string "insert"
replace_word: .string "replace"
delete_word: .string "delete"
show_word: .string "show"
help_word: .string "help"
quit_word: .string "quit"
