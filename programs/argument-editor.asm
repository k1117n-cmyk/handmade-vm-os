; Spec 047 editor: code/strings <=0x800, input 0x800, name 0x840, body 0x900.
; Flags 0xA00/0xA01; startup name 0xB00; persistent default 0xB20.
; Copy the startup argument before any syscall; direct entry R0=0 means no name.
    MOVI R3, 0
    CMP R0, R3
    JZ default_startup
    MOVI R6, 0xB00
    LDB R0, [R6]
    CMP R0, R3
    JNZ copy_startup
default_startup:
    MOVI R6, default_name
copy_startup:
    MOVI R1, 0xB20
startup_byte:
    LDB R0, [R6]
    STB [R1], R0
    CMP R0, R3
    JZ startup_done
    INC R1
    INC R6
    JUMP startup_byte
startup_done:
    MOVI R5, 0x900
    MOVI R0, 0
    STB [R5], R0
command_loop:
    MOVI R0, prompt_text
    SYSCALL 1
    CALLI read_line
    ; Recognize overflowing save/load from the consumed stream, not a cut token.
    MOVI R2, 0xA00
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JZ dispatch_input
    MOVI R3, 9
    CMP R5, R3
    JZ save_failed
    MOVI R3, 10
    CMP R5, R3
    JZ load_failed
dispatch_input:
    CALLI split_line
    MOVI R2, set_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_set
    MOVI R2, save_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_save
    MOVI R2, load_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_load
    ; show, help and quit accept only an empty argument.
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JNZ do_unknown
    MOVI R2, show_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_show
    MOVI R2, help_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_help
    MOVI R2, quit_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_quit
    JUMP do_unknown
do_set:
    MOVI R3, 0
    CMP R7, R3
    JNZ store_line
    MOVI R0, text_prompt
    SYSCALL 1
    CALLI read_line
    MOVI R6, 0x800
store_line:
    CALLI copy_line
    JUMP command_loop
do_show:
    MOVI R0, 0x900
    SYSCALL 1
    JUMP print_newline
do_save:
    CALLI prepare_name
    MOVI R3, 0
    CMP R0, R3
    JNZ save_failed
    LDB R0, [R1]
    CMP R0, R3
    JNZ save_named
    MOVI R1, 0xB20
save_named:
    MOVI R0, 0x900
    SYSCALL 9
save_result:
    MOVI R3, 0
    CMP R0, R3
    JNZ save_failed
    MOVI R0, saved_text
    JUMP storage_notice
save_failed:
    MOVI R0, save_failed_text
    JUMP storage_notice
do_load:
    CALLI prepare_name
    MOVI R3, 0
    CMP R0, R3
    JNZ load_failed
    LDB R0, [R1]
    CMP R0, R3
    JNZ load_named
    MOVI R1, 0xB20
load_named:
    MOVI R0, 0x900
    SYSCALL 10
load_result:
    MOVI R3, 0
    CMP R0, R3
    JNZ load_failed
    MOVI R0, loaded_text
    JUMP storage_notice
load_failed:
    MOVI R0, load_failed_text
storage_notice:
    SYSCALL 1
    JUMP command_loop
do_help:
    MOVI R0, help_text
    SYSCALL 1
    MOVI R0, file_help_text
    SYSCALL 1
    MOVI R0, load_help_text
    SYSCALL 1
    JUMP command_loop
do_quit:
    MOVI R0, goodbye_text
    SYSCALL 1
    HALT
do_unknown:
    MOVI R0, unknown_text
    SYSCALL 1
    JUMP command_loop
print_newline:
    MOVI R0, 10
    SYSCALL 3
    JUMP command_loop

; R6: argument. R0: 0 valid/default, 1 invalid; R1: name buffer.
; Scratch: R0..R7 and flags. Spaces may only trail the name.
prepare_name:
    MOVI R2, 0xA00
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JNZ bad_name
    INC R2
    LDB R0, [R2]
    CMP R0, R3
    JNZ bad_name
    MOVI R1, 0x840
    MOVI R2, 0x85F
    MOVI R4, 32
name_copy:
    LDB R0, [R6]
    CMP R0, R3
    JZ name_done
    CMP R0, R4
    JZ name_padding
    CMP R1, R2
    JZ bad_name
    STB [R1], R0
    INC R1
    INC R6
    JUMP name_copy
name_padding:
    INC R6
    LDB R0, [R6]
    CMP R0, R3
    JZ name_done
    CMP R0, R4
    JZ name_padding
    JUMP bad_name
name_done:
    MOVI R0, 0
    STB [R1], R0
    MOVI R1, 0x840
    RET
bad_name:
    MOVI R0, 1
    RET

; R6: source. Clobbers R0/R3/R5/R6 and flags; preserves R1/R2/R4/R7.
copy_line:
    MOVI R5, 0x900
    MOVI R3, 0
copy_byte:
    LDB R0, [R6]
    STB [R5], R0
    CMP R0, R3
    JZ copy_done
    INC R6
    INC R5
    JUMP copy_byte
copy_done:
    RET

; end_copy_line

; R6: argument pointer, R7: separator present. Clobbers R0/R2/R3 and flags.
split_line:
    MOVI R6, 0x800
    MOVI R7, 0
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
    MOVI R7, 1
skip_separator:
    INC R6
    LDB R0, [R6]
    CMP R0, R2
    JZ skip_separator
split_done:
    RET

; R0..R7 are scratch. R5 tracks full save/load tokens (9/10), including overflow.
read_line:
    MOVI R5, 0
    MOVI R7, 0
    MOVI R0, 0
    MOVI R2, 0xA00
    STB [R2], R0
    INC R2
    STB [R2], R0
    MOVI R1, 0x800
read_loop:
    SYSCALL 2
    MOVI R2, 10
    CMP R0, R2
    JZ finish_input
    MOVI R2, 13
    CMP R0, R2
    JZ read_loop
    CALLI track_storage_command
    MOVI R2, 0
    CMP R0, R2
    JNZ input_capacity
    MOVI R2, 0xA01
    MOVI R3, 1
    STB [R2], R3
input_capacity:
    MOVI R2, 0x83F
    CMP R1, R2
    JZ input_overflow
    STB [R1], R0
    INC R1
    JUMP read_loop
input_overflow:
    MOVI R2, 0xA00
    MOVI R3, 1
    STB [R2], R3
    JUMP read_loop
finish_input:
    MOVI R2, 1
    CMP R7, R2
    JNZ finish_buffer
    LDB R2, [R6]
    MOVI R3, 0
    CMP R2, R3
    JZ finish_buffer
    MOVI R5, 0
finish_buffer:
    MOVI R0, 0
    STB [R1], R0
    RET

; Track the first command token while consuming the entire input line.
; R7: 0 leading spaces, 1 matching, 2 complete, 3 other command.
; R6: expected token cursor; R5: save=9/load=10 candidate, else 0.
; Preserve input byte R0 and buffer cursor R1; scratch R2/R3.
track_storage_command:
    MOVI R2, 0
    CMP R7, R2
    JZ track_leading
    MOVI R2, 1
    CMP R7, R2
    JZ track_match
    RET
track_leading:
    MOVI R2, 32
    CMP R0, R2
    JZ track_return
    MOVI R2, 115
    CMP R0, R2
    JZ track_save
    MOVI R2, 108
    CMP R0, R2
    JZ track_load
    JUMP track_reject
track_save:
    MOVI R6, save_word
    MOVI R5, 9
    MOVI R7, 1
    JUMP track_match
track_load:
    MOVI R6, load_word
    MOVI R5, 10
    MOVI R7, 1
track_match:
    MOVI R2, 0
    CMP R0, R2
    JZ track_separator
    MOVI R2, 32
    CMP R0, R2
    JZ track_separator
    LDB R2, [R6]
    CMP R0, R2
    JNZ track_reject
    INC R6
    RET
track_separator:
    LDB R2, [R6]
    MOVI R3, 0
    CMP R2, R3
    JNZ track_reject
    MOVI R7, 2
track_return:
    RET
track_reject:
    MOVI R5, 0
    MOVI R7, 3
    RET

; R2: comparison string. R1 is initialized internally from 0x800.
; R0: 1 if equal, else 0. Clobbers R0..R4 and zero flag.
compare_command:
    MOVI R1, 0x800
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

prompt_text: .string "Editor> "
help_text: .string "Commands:\nhelp: show help\nset [text]: replace the stored line or read a line\nshow: print the stored line\n"
file_help_text: .string "save [name]: write the stored line (default: startup name or line.txt)\n"
load_help_text: .string "load [name]: read the stored line (default: startup name or line.txt)\nquit: return to shell\n"
default_name: .string "line.txt"
goodbye_text: .string "Goodbye from editor\n"
unknown_text: .string "Unknown command\n"
help_word: .string "help"
quit_word: .string "quit"
text_prompt: .string "Text> "
set_word: .string "set"
show_word: .string "show"

save_word: .string "save"
load_word: .string "load"
saved_text: .string "Saved.\n"
save_failed_text: .string "Save failed.\n"
loaded_text: .string "Loaded.\n"
load_failed_text: .string "Load failed.\n"
