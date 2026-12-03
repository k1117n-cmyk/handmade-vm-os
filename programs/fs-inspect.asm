; Day 51: header/directory validation and explicit format; no file writes.
; Code/constants <0x4000; FS scratch 0x4000..0x467F; input 0x5300.
command_loop:
 MOVI R0, prompt_text
 SYSCALL 1
 CALLI fs_read_line
 MOVI R1, 0x5380
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JNZ input_rejected
 INC R1
 LDB R0, [R1]
 CMP R0, R2
 JNZ input_rejected
MOVI R1, 0x5300
 MOVI R2, help_word
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ do_help
MOVI R1, 0x5300
 MOVI R2, format_word
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ do_format
MOVI R1, 0x5300
 MOVI R2, list_word
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ do_list
MOVI R1, 0x5300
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
do_format:
 CALLI fs_format
 MOVI R2, 0
 CMP R0, R2
 JNZ format_failed
 MOVI R0, formatted_text
 JUMP print_notice
format_failed:
 MOVI R0, format_failed_text
 JUMP print_notice
do_list:
 CALLI fs_list
 MOVI R2, 0
 CMP R0, R2
 JZ command_loop
 MOVI R2, 1
 CMP R0, R2
 JNZ invalid_fs
 MOVI R0, read_failed_text
 JUMP print_notice
invalid_fs:
 MOVI R0, invalid_text
print_notice:
 SYSCALL 1
 JUMP command_loop
do_quit:
 MOVI R0, goodbye_text
 SYSCALL 1
 HALT
; BEGIN_FS_PARTS
fs_read_line:
    MOVI R1, 0x5300
    MOVI R2, 0
    MOVI R4, 0x5380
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
    MOVI R4, 0x5381
    MOVI R0, 1
    STB [R4], R0
    JUMP read_byte
read_overflow:
    MOVI R4, 0x5380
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
validate_header:
 MOVI R1, 0x4000
 LDB R3, [R1]
 MOVI R4, 72
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 86
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 70
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 83
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 1
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 9
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 16
 CMP R3, R4
 JNZ invalid_result
 INC R1
 LDB R3, [R1]
 MOVI R4, 8
 CMP R3, R4
 JNZ invalid_result
 INC R1
 MOVI R6, 0x4200
 MOVI R4, 0
vh_next:
 LDB R3, [R1]
 CMP R3, R4
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vh_next
 MOVI R0, 0
 RET
validate_directory:
vd0:
 MOVI R1, 16896
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd0_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd0_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd0_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd0_char
 MOVI R4, name_rest
vd0_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd0_accepted
 INC R4
 JUMP vd0_char
vd0_accepted:
 INC R1
 INC R2
 JUMP vd0_name
vd0_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 16929
vd0_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd0_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd0_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd0_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd0_length_ok:
 INC R1
 JUMP vd0_zero_setup
vd0_empty:
 MOVI R1, 16896
vd0_zero_setup:
 MOVI R6, 16960
 MOVI R7, 0
vd0_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd0_zeros
vd1:
 MOVI R1, 16960
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd1_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd1_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd1_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd1_char
 MOVI R4, name_rest
vd1_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd1_accepted
 INC R4
 JUMP vd1_char
vd1_accepted:
 INC R1
 INC R2
 JUMP vd1_name
vd1_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 16993
vd1_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd1_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd1_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd1_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd1_length_ok:
 INC R1
 JUMP vd1_zero_setup
vd1_empty:
 MOVI R1, 16960
vd1_zero_setup:
 MOVI R6, 17024
 MOVI R7, 0
vd1_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd1_zeros
vd2:
 MOVI R1, 17024
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd2_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd2_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd2_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd2_char
 MOVI R4, name_rest
vd2_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd2_accepted
 INC R4
 JUMP vd2_char
vd2_accepted:
 INC R1
 INC R2
 JUMP vd2_name
vd2_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17057
vd2_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd2_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd2_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd2_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd2_length_ok:
 INC R1
 JUMP vd2_zero_setup
vd2_empty:
 MOVI R1, 17024
vd2_zero_setup:
 MOVI R6, 17088
 MOVI R7, 0
vd2_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd2_zeros
vd3:
 MOVI R1, 17088
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd3_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd3_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd3_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd3_char
 MOVI R4, name_rest
vd3_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd3_accepted
 INC R4
 JUMP vd3_char
vd3_accepted:
 INC R1
 INC R2
 JUMP vd3_name
vd3_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17121
vd3_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd3_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd3_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd3_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd3_length_ok:
 INC R1
 JUMP vd3_zero_setup
vd3_empty:
 MOVI R1, 17088
vd3_zero_setup:
 MOVI R6, 17152
 MOVI R7, 0
vd3_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd3_zeros
vd4:
 MOVI R1, 17152
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd4_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd4_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd4_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd4_char
 MOVI R4, name_rest
vd4_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd4_accepted
 INC R4
 JUMP vd4_char
vd4_accepted:
 INC R1
 INC R2
 JUMP vd4_name
vd4_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17185
vd4_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd4_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd4_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd4_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd4_length_ok:
 INC R1
 JUMP vd4_zero_setup
vd4_empty:
 MOVI R1, 17152
vd4_zero_setup:
 MOVI R6, 17216
 MOVI R7, 0
vd4_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd4_zeros
vd5:
 MOVI R1, 17216
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd5_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd5_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd5_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd5_char
 MOVI R4, name_rest
vd5_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd5_accepted
 INC R4
 JUMP vd5_char
vd5_accepted:
 INC R1
 INC R2
 JUMP vd5_name
vd5_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17249
vd5_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd5_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd5_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd5_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd5_length_ok:
 INC R1
 JUMP vd5_zero_setup
vd5_empty:
 MOVI R1, 17216
vd5_zero_setup:
 MOVI R6, 17280
 MOVI R7, 0
vd5_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd5_zeros
vd6:
 MOVI R1, 17280
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd6_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd6_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd6_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd6_char
 MOVI R4, name_rest
vd6_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd6_accepted
 INC R4
 JUMP vd6_char
vd6_accepted:
 INC R1
 INC R2
 JUMP vd6_name
vd6_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17313
vd6_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd6_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd6_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd6_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd6_length_ok:
 INC R1
 JUMP vd6_zero_setup
vd6_empty:
 MOVI R1, 17280
vd6_zero_setup:
 MOVI R6, 17344
 MOVI R7, 0
vd6_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd6_zeros
vd7:
 MOVI R1, 17344
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd7_empty
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R2, 0
vd7_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd7_nul
 MOVI R7, 31
 CMP R2, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R2, R7
 JZ vd7_char
 MOVI R4, name_rest
vd7_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ vd7_accepted
 INC R4
 JUMP vd7_char
vd7_accepted:
 INC R1
 INC R2
 JUMP vd7_name
vd7_nul:
 CMP R2, R7
 JZ invalid_result
 MOVI R6, 17377
vd7_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd7_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ vd7_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ vd7_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
vd7_length_ok:
 INC R1
 JUMP vd7_zero_setup
vd7_empty:
 MOVI R1, 17344
vd7_zero_setup:
 MOVI R6, 17408
 MOVI R7, 0
vd7_zeros:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ vd7_zeros
MOVI R1, 16896
 MOVI R2, 16960
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_1_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_1_done
 INC R1
 INC R2
dup0_1_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_1_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_1_next
dup0_1_done:
MOVI R1, 16896
 MOVI R2, 17024
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_2_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_2_done
 INC R1
 INC R2
dup0_2_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_2_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_2_next
dup0_2_done:
MOVI R1, 16896
 MOVI R2, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_3_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_3_done
 INC R1
 INC R2
dup0_3_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_3_next
dup0_3_done:
MOVI R1, 16896
 MOVI R2, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_4_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_4_done
 INC R1
 INC R2
dup0_4_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_4_next
dup0_4_done:
MOVI R1, 16896
 MOVI R2, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_5_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_5_done
 INC R1
 INC R2
dup0_5_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_5_next
dup0_5_done:
MOVI R1, 16896
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_6_done
 INC R1
 INC R2
dup0_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_6_next
dup0_6_done:
MOVI R1, 16896
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup0_7_done
 INC R1
 INC R2
dup0_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup0_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup0_7_next
dup0_7_done:
MOVI R1, 16960
 MOVI R2, 17024
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_2_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_2_done
 INC R1
 INC R2
dup1_2_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_2_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_2_next
dup1_2_done:
MOVI R1, 16960
 MOVI R2, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_3_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_3_done
 INC R1
 INC R2
dup1_3_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_3_next
dup1_3_done:
MOVI R1, 16960
 MOVI R2, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_4_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_4_done
 INC R1
 INC R2
dup1_4_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_4_next
dup1_4_done:
MOVI R1, 16960
 MOVI R2, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_5_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_5_done
 INC R1
 INC R2
dup1_5_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_5_next
dup1_5_done:
MOVI R1, 16960
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_6_done
 INC R1
 INC R2
dup1_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_6_next
dup1_6_done:
MOVI R1, 16960
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup1_7_done
 INC R1
 INC R2
dup1_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup1_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup1_7_next
dup1_7_done:
MOVI R1, 17024
 MOVI R2, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_3_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup2_3_done
 INC R1
 INC R2
dup2_3_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup2_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup2_3_next
dup2_3_done:
MOVI R1, 17024
 MOVI R2, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_4_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup2_4_done
 INC R1
 INC R2
dup2_4_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup2_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup2_4_next
dup2_4_done:
MOVI R1, 17024
 MOVI R2, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_5_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup2_5_done
 INC R1
 INC R2
dup2_5_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup2_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup2_5_next
dup2_5_done:
MOVI R1, 17024
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup2_6_done
 INC R1
 INC R2
dup2_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup2_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup2_6_next
dup2_6_done:
MOVI R1, 17024
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup2_7_done
 INC R1
 INC R2
dup2_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup2_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup2_7_next
dup2_7_done:
MOVI R1, 17088
 MOVI R2, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_4_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup3_4_done
 INC R1
 INC R2
dup3_4_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup3_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup3_4_next
dup3_4_done:
MOVI R1, 17088
 MOVI R2, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_5_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup3_5_done
 INC R1
 INC R2
dup3_5_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup3_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup3_5_next
dup3_5_done:
MOVI R1, 17088
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup3_6_done
 INC R1
 INC R2
dup3_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup3_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup3_6_next
dup3_6_done:
MOVI R1, 17088
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup3_7_done
 INC R1
 INC R2
dup3_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup3_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup3_7_next
dup3_7_done:
MOVI R1, 17152
 MOVI R2, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_5_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup4_5_done
 INC R1
 INC R2
dup4_5_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup4_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup4_5_next
dup4_5_done:
MOVI R1, 17152
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup4_6_done
 INC R1
 INC R2
dup4_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup4_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup4_6_next
dup4_6_done:
MOVI R1, 17152
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup4_7_done
 INC R1
 INC R2
dup4_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup4_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup4_7_next
dup4_7_done:
MOVI R1, 17216
 MOVI R2, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup5_6_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup5_6_done
 INC R1
 INC R2
dup5_6_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup5_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup5_6_next
dup5_6_done:
MOVI R1, 17216
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup5_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup5_7_done
 INC R1
 INC R2
dup5_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup5_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup5_7_next
dup5_7_done:
MOVI R1, 17280
 MOVI R2, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup6_7_done
 LDB R4, [R2]
 CMP R4, R5
 JZ dup6_7_done
 INC R1
 INC R2
dup6_7_next:
 LDB R3, [R1]
 LDB R4, [R2]
 CMP R3, R4
 JNZ dup6_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R2
 JUMP dup6_7_next
dup6_7_done:
MOVI R0, 0
 RET
invalid_result:
 MOVI R0, 1
 RET
fs_mount:
 MOVI R0, 0x4000
 MOVI R1, 0
 SYSCALL 14
 MOVI R2, 0
 CMP R0, R2
 JNZ mount_io_failed
 CALLI validate_header
 MOVI R2, 0
 CMP R0, R2
 JNZ mount_invalid
 MOVI R0, 0x4200
 MOVI R1, 1
 SYSCALL 14
 MOVI R2, 0
 CMP R0, R2
 JNZ mount_io_failed
 CALLI validate_directory
 MOVI R2, 0
 CMP R0, R2
 JNZ mount_invalid
 RET
mount_invalid:
 MOVI R0, 2
 RET
mount_io_failed:
 MOVI R0, 1
 RET
fs_format:
 MOVI R1, 0x4400
 MOVI R2, 0x4600
 MOVI R0, 0
format_zero:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ format_zero
 MOVI R1, 0
format_write:
 MOVI R0, 0x4400
 SYSCALL 15
 MOVI R2, 0
 CMP R0, R2
 JNZ format_return
 INC R1
 MOVI R2, 16
 CMP R1, R2
 JNZ format_write
 MOVI R1, 0x4000
 MOVI R2, 0x4200
 MOVI R0, 0
format_header_zero:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ format_header_zero
 MOVI R1, 0x4000
 MOVI R0, 72
 STB [R1], R0
 INC R1
 MOVI R0, 86
 STB [R1], R0
 INC R1
 MOVI R0, 70
 STB [R1], R0
 INC R1
 MOVI R0, 83
 STB [R1], R0
 INC R1
 MOVI R0, 1
 STB [R1], R0
 INC R1
 MOVI R0, 9
 STB [R1], R0
 INC R1
 MOVI R0, 16
 STB [R1], R0
 INC R1
 MOVI R0, 8
 STB [R1], R0
 INC R1
 MOVI R0, 0x4000
 MOVI R1, 0
 SYSCALL 15
format_return:
 RET
; Count up to the supplied value while maintaining three decimal digits.
print_length:
 MOVI R1, 0
 MOVI R2, 48
 MOVI R3, 48
 MOVI R4, 48
 MOVI R6, 58
pl_next:
 CMP R1, R0
 JZ pl_ready
 INC R1
 INC R4
 CMP R4, R6
 JNZ pl_next
 MOVI R4, 48
 INC R3
 CMP R3, R6
 JNZ pl_next
 MOVI R3, 48
 INC R2
 JUMP pl_next
pl_ready:
 MOVI R5, 0x4660
 STB [R5], R2
 INC R5
 STB [R5], R3
 INC R5
 STB [R5], R4
 INC R5
 MOVI R7, 0
 STB [R5], R7
 MOVI R0, 0x4660
 MOVI R7, 48
 CMP R2, R7
 JNZ pl_print
 INC R0
 CMP R3, R7
 JNZ pl_print
 INC R0
pl_print:
 SYSCALL 1
 RET
fs_list:
 CALLI fs_mount
 MOVI R2, 0
 CMP R0, R2
 JNZ list_return
 MOVI R1, 0x4620
 STB [R1], R0
MOVI R1, 16896
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list0_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 16897
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 16929
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list0_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list0_low
 MOVI R0, 512
list0_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list0_add:
 CMP R2, R3
 JZ list0_print
 INC R0
 INC R3
 JUMP list0_add
list0_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list0_done:
MOVI R1, 16960
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list1_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 16961
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 16993
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list1_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list1_low
 MOVI R0, 512
list1_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list1_add:
 CMP R2, R3
 JZ list1_print
 INC R0
 INC R3
 JUMP list1_add
list1_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list1_done:
MOVI R1, 17024
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list2_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17025
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17057
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list2_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list2_low
 MOVI R0, 512
list2_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list2_add:
 CMP R2, R3
 JZ list2_print
 INC R0
 INC R3
 JUMP list2_add
list2_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list2_done:
MOVI R1, 17088
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list3_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17089
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17121
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list3_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list3_low
 MOVI R0, 512
list3_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list3_add:
 CMP R2, R3
 JZ list3_print
 INC R0
 INC R3
 JUMP list3_add
list3_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list3_done:
MOVI R1, 17152
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list4_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17153
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17185
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list4_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list4_low
 MOVI R0, 512
list4_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list4_add:
 CMP R2, R3
 JZ list4_print
 INC R0
 INC R3
 JUMP list4_add
list4_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list4_done:
MOVI R1, 17216
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list5_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17217
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17249
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list5_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list5_low
 MOVI R0, 512
list5_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list5_add:
 CMP R2, R3
 JZ list5_print
 INC R0
 INC R3
 JUMP list5_add
list5_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list5_done:
MOVI R1, 17280
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list6_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17281
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17313
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list6_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list6_low
 MOVI R0, 512
list6_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list6_add:
 CMP R2, R3
 JZ list6_print
 INC R0
 INC R3
 JUMP list6_add
list6_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list6_done:
MOVI R1, 17344
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JZ list7_done
 MOVI R1, 0x4620
 MOVI R0, 1
 STB [R1], R0
 MOVI R0, 17345
 SYSCALL 1
 MOVI R0, 32
 SYSCALL 3
 MOVI R1, 17377
 LDB R2, [R1]
 MOVI R0, 0
 MOVI R3, 0
 CMP R2, R3
 JZ list7_low
 MOVI R0, 256
 MOVI R3, 1
 CMP R2, R3
 JZ list7_low
 MOVI R0, 512
list7_low:
 INC R1
 LDB R2, [R1]
 MOVI R3, 0
list7_add:
 CMP R2, R3
 JZ list7_print
 INC R0
 INC R3
 JUMP list7_add
list7_print:
 CALLI print_length
 MOVI R0, bytes_text
 SYSCALL 1
list7_done:
MOVI R1, 0x4620
 LDB R0, [R1]
 MOVI R2, 0
 CMP R0, R2
 JNZ list_success
 MOVI R0, empty_text
 SYSCALL 1
list_success:
 MOVI R0, 0
list_return:
 RET
; END_FS_PARTS
prompt_text:
 .string "FS> "
help_word:
 .string "help"
format_word:
 .string "mkfs YES"
list_word:
 .string "ls"
quit_word:
 .string "quit"
help_text:
 .string "help: show commands\nmkfs YES: erase disk and initialize filesystem\nls: list names and lengths\nquit: exit\n"
unknown_text:
 .string "Unknown command.\n"
rejected_text:
 .string "Input rejected.\n"
formatted_text:
 .string "Formatted.\n"
format_failed_text:
 .string "Format failed.\n"
read_failed_text:
 .string "Read failed.\n"
invalid_text:
 .string "Invalid filesystem.\n"
empty_text:
 .string "Empty.\n"
bytes_text:
 .string " bytes\n"
goodbye_text:
 .string "Goodbye from fs inspect\n"
name_first:
 .string "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
name_rest:
 .string "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
