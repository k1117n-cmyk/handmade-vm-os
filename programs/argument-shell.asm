; Spec 047 shell: code/strings <=0x800; input 0x800; name 0x840; flags 0xA00/0xA01.
command_loop:
    MOVI R0, prompt_text
    SYSCALL 1
    CALLI read_line
    MOVI R3, 11
    CMP R5, R3
    JNZ dispatch_input
    MOVI R2, 0xA00
    LDB R0, [R2]
    MOVI R3, 0
    CMP R0, R3
    JNZ editor_failed
    INC R2
    LDB R0, [R2]
    CMP R0, R3
    JNZ editor_failed
dispatch_input:
    CALLI split_line
    MOVI R2, echo_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_echo
    MOVI R2, edit_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_edit
    ; help, quit and run accept only an empty argument.
    LDB R0, [R6]
    MOVI R3, 0
    CMP R0, R3
    JNZ do_unknown
    MOVI R2, run_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_run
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
do_run:
    SYSCALL 6
    MOVI R3, 0
    CMP R0, R3
    JNZ run_failed
    MOVI R0, run_finished_text
    JUMP launch_notice
run_failed:
    MOVI R0, run_failed_text
    JUMP launch_notice
do_edit:
    CALLI prepare_name
    MOVI R3, 0
    CMP R0, R3
    JNZ editor_failed
    MOVI R0, 0x840
    SYSCALL 11
    MOVI R3, 0
    CMP R0, R3
    JNZ editor_failed
    MOVI R0, editor_finished_text
    JUMP launch_notice
editor_failed:
    MOVI R0, editor_failed_text
launch_notice:
    SYSCALL 1
    JUMP command_loop
do_help:
    MOVI R0, help_text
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
do_echo:
    MOVI R3, 0
    CMP R7, R3
    JZ read_echo_text
print_argument:
    LDB R0, [R6]
    CMP R0, R3
    JZ print_newline
    SYSCALL 3
    INC R6
    JUMP print_argument
read_echo_text:
    MOVI R0, text_prompt
    SYSCALL 1
    CALLI read_line
    MOVI R0, 0x800
    SYSCALL 1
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

; R0..R7 are scratch. R5 tracks the full edit token (11), including overflow.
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
    CALLI track_edit_command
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
; R6: expected token cursor; R5: edit=11 candidate, else 0.
; Preserve input byte R0 and buffer cursor R1; scratch R2/R3.
track_edit_command:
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
    MOVI R2, 101
    CMP R0, R2
    JNZ track_reject
    MOVI R6, edit_word
    MOVI R5, 11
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

prompt_text: .string "Command> "
help_text: .string "Commands:\nhelp: show help\necho [text]: print text or read a line\nrun: start run-child.bin\nedit [name]: start argument-editor.bin\nquit: quit\n"
goodbye_text: .string "Goodbye from Handmade VM\n"
unknown_text: .string "Unknown command\n"
help_word: .string "help"
quit_word: .string "quit"
echo_word: .string "echo"
text_prompt: .string "Text> "
run_word: .string "run"
edit_word: .string "edit"
run_finished_text: .string "Run finished.\n"
run_failed_text: .string "Run failed.\n"
editor_finished_text: .string "Editor finished.\n"
editor_failed_text: .string "Editor failed.\n"
