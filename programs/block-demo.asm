; Day 50: direct/monitor entry. Media: disk.img, block 15 only.
; Code/constants <=0x4000; data 0x5000..0x5281; CALLI depth one.
command_loop:
    MOVI R0, prompt_text
    SYSCALL 1
    CALLI read_line
    MOVI R1, 0x5280
    LDB R0, [R1]
    MOVI R2, 0
    CMP R0, R2
    JNZ input_rejected
    INC R1
    LDB R0, [R1]
    CMP R0, R2
    JNZ input_rejected
    MOVI R1, 0x5200
    MOVI R2, help_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_help
    MOVI R1, 0x5200
    MOVI R2, write_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_write
    MOVI R1, 0x5200
    MOVI R2, read_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_read
    MOVI R1, 0x5200
    MOVI R2, quit_word
    CALLI compare_command
    MOVI R3, 1
    CMP R0, R3
    JZ do_quit
    MOVI R0, unknown_text
    JUMP print_notice
input_rejected:
    MOVI R0, rejected_text
    JUMP print_notice
do_help:
    MOVI R0, help_text
    JUMP print_notice
do_write:
    CALLI fill_pattern
    MOVI R0, 0x5000
    MOVI R1, 15
    SYSCALL 15
    MOVI R2, 0
    CMP R0, R2
    JNZ write_failed
    MOVI R0, written_text
    JUMP print_notice
write_failed:
    MOVI R0, write_failed_text
    JUMP print_notice
do_read:
    MOVI R0, 0x5000
    MOVI R1, 15
    SYSCALL 14
    MOVI R2, 0
    CMP R0, R2
    JNZ read_failed
    CALLI verify_pattern
    MOVI R2, 0
    CMP R0, R2
    JNZ read_mismatch
    MOVI R0, verified_text
    JUMP print_notice
read_failed:
    MOVI R0, read_failed_text
    JUMP print_notice
read_mismatch:
    MOVI R0, mismatch_text
print_notice:
    SYSCALL 1
    JUMP command_loop
do_quit:
    MOVI R0, goodbye_text
    SYSCALL 1
    HALT
; BEGIN_BLOCK_PARTS
read_line:
    MOVI R1, 0x5200
    MOVI R2, 0
    MOVI R4, 0x5280
    MOVI R0, 0
    STB [R4], R0
    INC R4
    STB [R4], R0
read_byte:
    SYSCALL 2
    MOVI R3, 10
    CMP R0, R3
    JZ read_done
    MOVI R3, 13
    CMP R0, R3
    JZ read_byte
    MOVI R3, 0
    CMP R0, R3
    JZ read_nul
    MOVI R3, 127
    CMP R2, R3
    JZ read_overflow
    STB [R1], R0
    INC R1
    INC R2
    JUMP read_byte
read_nul:
    MOVI R4, 0x5281
    MOVI R0, 1
    STB [R4], R0
    JUMP read_byte
read_overflow:
    MOVI R4, 0x5280
    MOVI R0, 1
    STB [R4], R0
    JUMP read_byte
read_done:
    MOVI R0, 0
    STB [R1], R0
    RET
compare_command:
    LDB R3, [R1]
    LDB R4, [R2]
    CMP R3, R4
    JNZ compare_no
    MOVI R5, 0
    CMP R3, R5
    JZ compare_yes
    INC R1
    INC R2
    JUMP compare_command
compare_yes:
    MOVI R0, 1
    RET
compare_no:
    MOVI R0, 0
    RET
fill_pattern:
    MOVI R1, 0x5000
    MOVI R2, 0
    MOVI R3, 0x5200
fill_next:
    STB [R1], R2
    INC R1
    INC R2
    CMP R1, R3
    JNZ fill_next
    MOVI R0, 0
    RET
verify_pattern:
    MOVI R1, 0x5000
    MOVI R2, 0
    MOVI R3, 256
    MOVI R4, 0x5200
verify_next:
    LDB R0, [R1]
    CMP R0, R2
    JNZ verify_no
    INC R1
    INC R2
    CMP R2, R3
    JNZ verify_end_check
    MOVI R2, 0
verify_end_check:
    CMP R1, R4
    JNZ verify_next
    MOVI R0, 0
    RET
verify_no:
    MOVI R0, 1
    RET
; END_BLOCK_PARTS
prompt_text:
    .string "Block> "
help_word:
    .string "help"
write_word:
    .string "write"
read_word:
    .string "read"
quit_word:
    .string "quit"
help_text:
    .string "help: show commands\nwrite: write pattern to block 15\nread: verify pattern in block 15\nquit: exit\n"
unknown_text:
    .string "Unknown command.\n"
rejected_text:
    .string "Input rejected.\n"
written_text:
    .string "Written: block 15, 512 bytes.\n"
write_failed_text:
    .string "Write failed.\n"
verified_text:
    .string "Read verified: block 15, 512 bytes.\n"
read_failed_text:
    .string "Read failed.\n"
mismatch_text:
    .string "Read mismatch.\n"
goodbye_text:
    .string "Goodbye from block demo\n"
