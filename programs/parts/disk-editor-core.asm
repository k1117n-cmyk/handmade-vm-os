; Day 53 editor components. K2 addresses relocated by 0x3000.
; No FS/host operation dispatch here; callers enforce the D5 main paths.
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
    MOVI R6, 0x5000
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
    MOVI R2, 0x50c1
    STB [R2], R0
    INC R2
    STB [R2], R0
    MOVI R1, 0x5000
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
    MOVI R2, 0x50c2
    MOVI R3, 1
    STB [R2], R3
input_capacity:
    MOVI R2, 0x507f
    CMP R1, R2
    JZ input_overflow
    STB [R1], R0
    INC R1
    JUMP read_loop
input_overflow:
    MOVI R2, 0x50c1
    MOVI R3, 1
    STB [R2], R3
    JUMP read_loop
finish_input:
    MOVI R0, 0
    STB [R1], R0
    RET

; R2=comparison string -> R0=1 equal, 0 unequal. R5/R6/R7 preserved.
compare_command:
    MOVI R1, 0x5000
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
    MOVI R2, 0x5100
    MOVI R5, 0x5140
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
    MOVI R1, 0x5080
    MOVI R2, 0x50c0
    MOVI R0, 0
prepare_clear:
    STB [R1], R0
    INC R1
    CMP R1, R2
    JNZ prepare_clear
    MOVI R1, 0x5080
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
    MOVI R4, 0x50c0
    LDB R2, [R4]
    INC R2
    JUMP edit_check_number
edit_insert_range:
    MOVI R4, 0x50c0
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
    MOVI R4, 0x50c0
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
    MOVI R5, 0x5080
    MOVI R4, 0x50c0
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
    MOVI R4, 0x50c0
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
    MOVI R4, 0x50c0
    STB [R4], R0
edit_success:
    MOVI R0, 0
    MOVI R4, 0x5991
    STB [R4], R0
    MOVI R0, 0
    RET
edit_reject:
    MOVI R0, 1
    RET
; END_MULTILINE_PARTS

; BEGIN_STORAGE_PARTS
; Encode valid K1 rows -> exact byte count R2. All other registers scratch.
encode_lines:
    MOVI R1, 0x50c0
    LDB R7, [R1]
    MOVI R6, 0
    MOVI R5, 0x5100
    MOVI R4, 0x5400
    MOVI R2, 0
    MOVI R3, 0
encode_row:
    CMP R6, R7
    JZ encode_done
    MOVI R1, 0
encode_byte:
    LDB R0, [R5]
    CMP R0, R3
    JZ encode_padding
    STB [R4], R0
    INC R5
    INC R4
    INC R2
    INC R1
    JUMP encode_byte
encode_padding:
    MOVI R3, 64
encode_skip:
    CMP R1, R3
    JZ encode_lf
    INC R5
    INC R1
    JUMP encode_skip
encode_lf:
    MOVI R0, 10
    STB [R4], R0
    INC R4
    INC R2
    INC R6
    MOVI R3, 0
    JUMP encode_row
encode_done:
    MOVI R0, 0
    RET

; R2=byte count -> R0=0/1. R2 preserved. Never changes live rows/count.
decode_lines:
    MOVI R0, 0
    MOVI R1, 513
decode_length:
    CMP R0, R1
    JZ decode_bad
    CMP R0, R2
    JZ decode_clear_start
    INC R0
    JUMP decode_length
decode_clear_start:
    MOVI R5, 0x5600
    MOVI R6, 0x5800
    MOVI R0, 0
decode_clear:
    STB [R5], R0
    INC R5
    CMP R5, R6
    JNZ decode_clear
    MOVI R1, 0x5400
    MOVI R4, 0
    MOVI R5, 0x5600
    MOVI R6, 0
    MOVI R7, 0
decode_byte:
    CMP R4, R2
    JZ decode_end
    MOVI R3, 8
    CMP R7, R3
    JZ decode_bad
    LDB R0, [R1]
    MOVI R3, 0
    CMP R0, R3
    JZ decode_bad
    MOVI R3, 13
    CMP R0, R3
    JZ decode_bad
    MOVI R3, 10
    CMP R0, R3
    JZ decode_padding
    MOVI R3, 63
    CMP R6, R3
    JZ decode_bad
    STB [R5], R0
    INC R5
    INC R6
    INC R1
    INC R4
    JUMP decode_byte
decode_padding:
    MOVI R3, 64
decode_skip:
    CMP R6, R3
    JZ decode_next
    INC R5
    INC R6
    JUMP decode_skip
decode_next:
    INC R7
    MOVI R6, 0
    INC R1
    INC R4
    JUMP decode_byte
decode_end:
    MOVI R3, 0
    CMP R6, R3
    JNZ decode_bad
    MOVI R1, 0x5800
    STB [R1], R7
    MOVI R0, 0
    RET
decode_bad:
    MOVI R0, 1
    RET

; Commit a fully validated staged image. Preserve R3/R4/R6/R7.
commit_lines:
    MOVI R0, 0
    MOVI R1, 0x5991
    STB [R1], R0
    MOVI R1, 0x5600
    MOVI R2, 0x5800
    MOVI R5, 0x5100
commit_byte:
    LDB R0, [R1]
    STB [R5], R0
    INC R1
    INC R5
    CMP R1, R2
    JNZ commit_byte
    LDB R0, [R1]
    MOVI R1, 0x50c0
    STB [R1], R0
    MOVI R0, 0
    RET

; R6=input argument -> R0=0/1. Normalize into 0x5300; all regs scratch.
prepare_storage_name:
    MOVI R0, 0
    MOVI R1, 0x5300
    MOVI R2, 0x5320
storage_name_clear:
    STB [R1], R0
    INC R1
    CMP R1, R2
    JNZ storage_name_clear
    MOVI R1, 0x5300
    MOVI R2, 0x531f
    MOVI R5, 0
storage_name_leading:
    LDB R0, [R6]
    MOVI R3, 32
    CMP R0, R3
    JNZ storage_name_begin
    INC R6
    JUMP storage_name_leading
storage_name_begin:
    MOVI R3, 0
    CMP R0, R3
    JNZ storage_name_copy
    MOVI R6, default_storage_name
storage_name_copy:
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JZ storage_name_done
    MOVI R3, 32
    CMP R0, R3
    JZ storage_name_trailing
    CMP R1, R2
    JZ storage_name_bad
    CALLI storage_name_character
    MOVI R3, 0
    CMP R7, R3
    JZ storage_name_bad
    STB [R1], R0
    INC R1
    INC R5
    INC R6
    JUMP storage_name_copy
storage_name_trailing:
    INC R6
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JZ storage_name_done
    MOVI R3, 32
    CMP R0, R3
    JZ storage_name_trailing
storage_name_bad:
    MOVI R0, 1
    RET
storage_name_done:
    MOVI R0, 0
    STB [R1], R0
    RET

; R0=byte, R5=position -> R7=0/1. Scratch R3/R4; preserve R0/R1/R2/R5/R6.
storage_name_character:
    MOVI R3, 48
    MOVI R4, 58
storage_digit:
    CMP R3, R4
    JZ storage_upper_start
    CMP R0, R3
    JZ storage_character_yes
    INC R3
    JUMP storage_digit
storage_upper_start:
    MOVI R3, 65
    MOVI R4, 91
storage_upper:
    CMP R3, R4
    JZ storage_lower_start
    CMP R0, R3
    JZ storage_character_yes
    INC R3
    JUMP storage_upper
storage_lower_start:
    MOVI R3, 97
    MOVI R4, 123
storage_lower:
    CMP R3, R4
    JZ storage_punctuation
    CMP R0, R3
    JZ storage_character_yes
    INC R3
    JUMP storage_lower
storage_punctuation:
    MOVI R3, 0
    CMP R5, R3
    JZ storage_character_no
    MOVI R3, 46
    CMP R0, R3
    JZ storage_character_yes
    MOVI R3, 95
    CMP R0, R3
    JZ storage_character_yes
    MOVI R3, 45
    CMP R0, R3
    JZ storage_character_yes
storage_character_no:
    MOVI R7, 0
    RET
storage_character_yes:
    MOVI R7, 1
    RET
; END_STORAGE_PARTS

; BEGIN_MULTILINE_STRINGS
prompt_text: .string "Multiline> "
help_text: .string "Commands:\nhelp: show help\nshow [n]: print all lines or one line\ninsert n [text]: insert before n (end: count+1)\n"
help_tail: .string "replace n [text]: replace line n\ndelete n: delete line n\nsave [name]: write lines (default: lines.txt)\nload [name]: read lines (default: lines.txt)\n"
help_recovery: .string "records: list recovery records and compare disk\nbackup name: back up current text\nrecover-text id [YES]: recover text from record\n"
help_recovery_tail: .string "recover-disk id [YES]: restore disk from before record\nforget id [YES]: delete recovery record\n"
help_quit: .string "quit: quit without saving\n"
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
default_storage_name: .string "lines.txt"
save_word: .string "save"
load_word: .string "load"
saved_text: .string "Saved.\n"
loaded_text: .string "Loaded.\n"
save_failed_text: .string "Save failed.\n"
load_failed_text: .string "Load failed.\n"
