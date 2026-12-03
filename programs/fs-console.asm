; Day 52: VM-side named put/get/remove and one-line console.
; Code/constants <0x4000; FS scratch 0x4000..0x46DF; input 0x5300.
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
JUMP parse_file_command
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
 MOVI R0, 0
vd0_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd0_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd0_name
vd0_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd1_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd1_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd1_name
vd1_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd2_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd2_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd2_name
vd2_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd3_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd3_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd3_name
vd3_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd4_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd4_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd4_name
vd4_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd5_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd5_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd5_name
vd5_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd6_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd6_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd6_name
vd6_nul:
 CMP R0, R7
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
 MOVI R0, 0
vd7_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ vd7_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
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
 INC R0
 JUMP vd7_name
vd7_nul:
 CMP R0, R7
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
 MOVI R0, 16960
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_1_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_1_done
 INC R1
 INC R0
dup0_1_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_1_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_1_next
dup0_1_done:
MOVI R1, 16896
 MOVI R0, 17024
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_2_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_2_done
 INC R1
 INC R0
dup0_2_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_2_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_2_next
dup0_2_done:
MOVI R1, 16896
 MOVI R0, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_3_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_3_done
 INC R1
 INC R0
dup0_3_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_3_next
dup0_3_done:
MOVI R1, 16896
 MOVI R0, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_4_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_4_done
 INC R1
 INC R0
dup0_4_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_4_next
dup0_4_done:
MOVI R1, 16896
 MOVI R0, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_5_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_5_done
 INC R1
 INC R0
dup0_5_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_5_next
dup0_5_done:
MOVI R1, 16896
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_6_done
 INC R1
 INC R0
dup0_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_6_next
dup0_6_done:
MOVI R1, 16896
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup0_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup0_7_done
 INC R1
 INC R0
dup0_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup0_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup0_7_next
dup0_7_done:
MOVI R1, 16960
 MOVI R0, 17024
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_2_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_2_done
 INC R1
 INC R0
dup1_2_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_2_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_2_next
dup1_2_done:
MOVI R1, 16960
 MOVI R0, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_3_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_3_done
 INC R1
 INC R0
dup1_3_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_3_next
dup1_3_done:
MOVI R1, 16960
 MOVI R0, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_4_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_4_done
 INC R1
 INC R0
dup1_4_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_4_next
dup1_4_done:
MOVI R1, 16960
 MOVI R0, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_5_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_5_done
 INC R1
 INC R0
dup1_5_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_5_next
dup1_5_done:
MOVI R1, 16960
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_6_done
 INC R1
 INC R0
dup1_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_6_next
dup1_6_done:
MOVI R1, 16960
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup1_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup1_7_done
 INC R1
 INC R0
dup1_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup1_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup1_7_next
dup1_7_done:
MOVI R1, 17024
 MOVI R0, 17088
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_3_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup2_3_done
 INC R1
 INC R0
dup2_3_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup2_3_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup2_3_next
dup2_3_done:
MOVI R1, 17024
 MOVI R0, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_4_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup2_4_done
 INC R1
 INC R0
dup2_4_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup2_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup2_4_next
dup2_4_done:
MOVI R1, 17024
 MOVI R0, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_5_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup2_5_done
 INC R1
 INC R0
dup2_5_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup2_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup2_5_next
dup2_5_done:
MOVI R1, 17024
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup2_6_done
 INC R1
 INC R0
dup2_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup2_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup2_6_next
dup2_6_done:
MOVI R1, 17024
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup2_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup2_7_done
 INC R1
 INC R0
dup2_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup2_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup2_7_next
dup2_7_done:
MOVI R1, 17088
 MOVI R0, 17152
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_4_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup3_4_done
 INC R1
 INC R0
dup3_4_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup3_4_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup3_4_next
dup3_4_done:
MOVI R1, 17088
 MOVI R0, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_5_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup3_5_done
 INC R1
 INC R0
dup3_5_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup3_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup3_5_next
dup3_5_done:
MOVI R1, 17088
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup3_6_done
 INC R1
 INC R0
dup3_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup3_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup3_6_next
dup3_6_done:
MOVI R1, 17088
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup3_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup3_7_done
 INC R1
 INC R0
dup3_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup3_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup3_7_next
dup3_7_done:
MOVI R1, 17152
 MOVI R0, 17216
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_5_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup4_5_done
 INC R1
 INC R0
dup4_5_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup4_5_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup4_5_next
dup4_5_done:
MOVI R1, 17152
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup4_6_done
 INC R1
 INC R0
dup4_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup4_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup4_6_next
dup4_6_done:
MOVI R1, 17152
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup4_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup4_7_done
 INC R1
 INC R0
dup4_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup4_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup4_7_next
dup4_7_done:
MOVI R1, 17216
 MOVI R0, 17280
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup5_6_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup5_6_done
 INC R1
 INC R0
dup5_6_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup5_6_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup5_6_next
dup5_6_done:
MOVI R1, 17216
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup5_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup5_7_done
 INC R1
 INC R0
dup5_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup5_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
 JUMP dup5_7_next
dup5_7_done:
MOVI R1, 17280
 MOVI R0, 17344
 MOVI R5, 0
 LDB R3, [R1]
 CMP R3, R5
 JZ dup6_7_done
 LDB R4, [R0]
 CMP R4, R5
 JZ dup6_7_done
 INC R1
 INC R0
dup6_7_next:
 LDB R3, [R1]
 LDB R4, [R0]
 CMP R3, R4
 JNZ dup6_7_done
 CMP R3, R5
 JZ invalid_result
 INC R1
 INC R0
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
 MOVI R3, 0
 CMP R0, R3
 JNZ mount_io_failed
 CALLI validate_header
 MOVI R3, 0
 CMP R0, R3
 JNZ mount_invalid
 MOVI R0, 0x4200
 MOVI R1, 1
 SYSCALL 14
 MOVI R3, 0
 CMP R0, R3
 JNZ mount_io_failed
 CALLI validate_directory
 MOVI R3, 0
 CMP R0, R3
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
; Console state: 5400 operation byte; 5404 text pointer LE word.
parse_file_command:
 MOVI R1, 0x5300
 LDB R3, [R1]
 MOVI R4, 112
 CMP R3, R4
 JNZ parse_after_put
 INC R1
 LDB R3, [R1]
 MOVI R4, 117
 CMP R3, R4
 JNZ parse_after_put
 INC R1
 LDB R3, [R1]
 MOVI R4, 116
 CMP R3, R4
 JNZ parse_after_put
 INC R1
 LDB R3, [R1]
 MOVI R4, 0
 CMP R3, R4
 JZ console_invalid_name
 MOVI R4, 32
 CMP R3, R4
 JNZ parse_after_put
 INC R1
 MOVI R3, 0
 MOVI R4, 0x5400
 STB [R4], R3
 JUMP console_copy_name
parse_after_put:
 MOVI R1, 0x5300
 LDB R3, [R1]
 MOVI R4, 103
 CMP R3, R4
 JNZ parse_after_get
 INC R1
 LDB R3, [R1]
 MOVI R4, 101
 CMP R3, R4
 JNZ parse_after_get
 INC R1
 LDB R3, [R1]
 MOVI R4, 116
 CMP R3, R4
 JNZ parse_after_get
 INC R1
 LDB R3, [R1]
 MOVI R4, 0
 CMP R3, R4
 JZ console_invalid_name
 MOVI R4, 32
 CMP R3, R4
 JNZ parse_after_get
 INC R1
 MOVI R3, 1
 MOVI R4, 0x5400
 STB [R4], R3
 JUMP console_copy_name
parse_after_get:
 MOVI R1, 0x5300
 LDB R3, [R1]
 MOVI R4, 114
 CMP R3, R4
 JNZ parse_after_rm
 INC R1
 LDB R3, [R1]
 MOVI R4, 109
 CMP R3, R4
 JNZ parse_after_rm
 INC R1
 LDB R3, [R1]
 MOVI R4, 0
 CMP R3, R4
 JZ console_invalid_name
 MOVI R4, 32
 CMP R3, R4
 JNZ parse_after_rm
 INC R1
 MOVI R3, 2
 MOVI R4, 0x5400
 STB [R4], R3
 JUMP console_copy_name
parse_after_rm:
 MOVI R0, unknown_text
 JUMP print_notice
console_copy_name:
 MOVI R3, 0x5200
 MOVI R4, 0x5220
 MOVI R5, 0
console_name_zero:
 STB [R3], R5
 INC R3
 CMP R3, R4
 JNZ console_name_zero
 MOVI R2, 0x5200
 MOVI R3, 0
console_name_next:
 LDB R0, [R1]
 MOVI R4, 0
 CMP R0, R4
 JZ console_name_end
 MOVI R4, 32
 CMP R0, R4
 JNZ console_name_char
 MOVI R4, 0x5400
 LDB R5, [R4]
 MOVI R4, 0
 CMP R5, R4
 JNZ console_invalid_name
 INC R1
 JUMP console_name_end
console_name_char:
 MOVI R4, 31
 CMP R3, R4
 JZ console_invalid_name
 STB [R2], R0
 INC R1
 INC R2
 INC R3
 JUMP console_name_next
console_name_end:
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 0
console_text_save:
 CMP R3, R1
 JZ console_text_saved
 INC R3
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ console_text_save
 MOVI R4, 0
 INC R5
 CMP R5, R7
 JNZ console_text_save
 MOVI R5, 0
 INC R6
 JUMP console_text_save
console_text_saved:
 MOVI R7, 21508
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
 MOVI R1, 0x5200
 CALLI validate_fs_name
 MOVI R3, 0
 CMP R0, R3
 JNZ console_invalid_name
 MOVI R4, 0x5400
 LDB R3, [R4]
 MOVI R4, 1
 CMP R3, R4
 JZ console_get
 MOVI R4, 2
 CMP R3, R4
 JZ console_remove
 MOVI R1, 0
 MOVI R7, 21510
 LDB R6, [R7]
 MOVI R5, 0
console_text_pointer_high:
 CMP R5, R6
 JZ console_text_pointer_middle_start
 MOVI R4, 0
console_text_pointer_high_byte:
 INC R1
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ console_text_pointer_high_byte
 INC R5
 JUMP console_text_pointer_high
console_text_pointer_middle_start:
 MOVI R7, 21509
 LDB R6, [R7]
 MOVI R5, 0
console_text_pointer_middle:
 CMP R5, R6
 JZ console_text_pointer_low_start
 MOVI R4, 0
console_text_pointer_middle_byte:
 INC R1
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ console_text_pointer_middle_byte
 INC R5
 JUMP console_text_pointer_middle
console_text_pointer_low_start:
 MOVI R7, 21508
 LDB R6, [R7]
 MOVI R5, 0
console_text_pointer_low:
 CMP R5, R6
 JZ console_text_pointer_loaded
 INC R1
 INC R5
 JUMP console_text_pointer_low
console_text_pointer_loaded:
 MOVI R2, 0
 MOVI R3, 0x5000
console_text_next:
 LDB R0, [R1]
 MOVI R4, 0
 CMP R0, R4
 JZ console_text_end
 MOVI R4, 63
 CMP R2, R4
 JZ console_too_long
 STB [R3], R0
 INC R1
 INC R2
 INC R3
 JUMP console_text_next
console_text_end:
 MOVI R0, 10
 STB [R3], R0
 INC R2
 MOVI R0, 0x5000
 MOVI R1, 0x5200
 CALLI fs_put
 MOVI R3, 0
 CMP R0, R3
 JNZ console_save_failed
 MOVI R0, saved_text
 JUMP print_notice
console_get:
 MOVI R0, 0x5000
 MOVI R1, 0x5200
 MOVI R2, 512
 CALLI fs_get
 MOVI R3, 0
 CMP R0, R3
 JNZ console_load_failed
 MOVI R3, 0
 CMP R2, R3
 JZ console_invalid_text
console_length_check:
 CMP R3, R2
 JZ console_check_text
 MOVI R4, 64
 CMP R3, R4
 JZ console_invalid_text
 INC R3
 JUMP console_length_check
console_check_text:
 MOVI R1, 0x5000
 MOVI R3, 0
console_check_byte:
 LDB R0, [R1]
 INC R3
 CMP R3, R2
 JZ console_check_lf
 MOVI R4, 0
 CMP R0, R4
 JZ console_invalid_text
 MOVI R4, 10
 CMP R0, R4
 JZ console_invalid_text
 MOVI R4, 13
 CMP R0, R4
 JZ console_invalid_text
 INC R1
 JUMP console_check_byte
console_check_lf:
 MOVI R4, 10
 CMP R0, R4
 JNZ console_invalid_text
 MOVI R0, 0
 STB [R1], R0
 MOVI R0, 0x5000
 SYSCALL 1
 MOVI R0, 10
 SYSCALL 3
 JUMP command_loop
console_remove:
 MOVI R1, 0x5200
 CALLI fs_remove
 MOVI R3, 0
 CMP R0, R3
 JNZ console_remove_failed
 MOVI R0, removed_text
 JUMP print_notice
console_invalid_name:
 MOVI R0, invalid_name_text
 JUMP print_notice
console_too_long:
 MOVI R0, too_long_text
 JUMP print_notice
console_save_failed:
 MOVI R0, save_failed_text
 JUMP print_notice
console_load_failed:
 MOVI R0, load_failed_text
 JUMP print_notice
console_remove_failed:
 MOVI R0, remove_failed_text
 JUMP print_notice
console_invalid_text:
 MOVI R0, invalid_text_text
 JUMP print_notice
; 4680 buffer pointer,4684 name pointer,4688 put/get input R2 (LE words).
; 468C slot byte,4690 entry pointer (LE word),4694 actual length (LE word).
; 4698 mode byte: put=0/get=1/remove=2; 469C minimum-free byte.
; Helper bytes 46C0 minimum free,46C8 matched slot; R2 is never assigned.
; Reserved 46E0..47FF is never changed. No PUSH/POP.
validate_fs_name:
 MOVI R3, 0
vfn_next:
 LDB R4, [R1]
 MOVI R5, 0
 CMP R4, R5
 JZ vfn_end
 MOVI R5, 31
 CMP R3, R5
 JZ vfn_bad
 MOVI R6, name_first
 MOVI R5, 0
 CMP R3, R5
 JZ vfn_char
 MOVI R6, name_rest
vfn_char:
 LDB R7, [R6]
 CMP R7, R5
 JZ vfn_bad
 CMP R7, R4
 JZ vfn_accept
 INC R6
 JUMP vfn_char
vfn_accept:
 INC R1
 INC R3
 JUMP vfn_next
vfn_end:
 CMP R3, R5
 JZ vfn_bad
 MOVI R0, 0
 RET
vfn_bad:
 MOVI R0, 1
 RET
find_fs_entry:
 MOVI R4, 0x46C0
 MOVI R3, 8
 STB [R4], R3
 MOVI R4, 0x46C8
 STB [R4], R3
 MOVI R3, 16896
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find0_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find0_done
 MOVI R5, 0
 STB [R4], R5
 JUMP find0_done
find0_used:
 INC R3
 MOVI R4, 0
find0_pointer:
 CMP R4, R1
 JZ find0_compare
 INC R4
 JUMP find0_pointer
find0_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find0_done
 MOVI R7, 0
 CMP R5, R7
 JZ find0_match
 INC R3
 INC R4
 JUMP find0_compare
find0_match:
 MOVI R4, 0x46C8
 MOVI R5, 0
 STB [R4], R5
find0_done:
 MOVI R3, 16960
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find1_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find1_done
 MOVI R5, 1
 STB [R4], R5
 JUMP find1_done
find1_used:
 INC R3
 MOVI R4, 0
find1_pointer:
 CMP R4, R1
 JZ find1_compare
 INC R4
 JUMP find1_pointer
find1_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find1_done
 MOVI R7, 0
 CMP R5, R7
 JZ find1_match
 INC R3
 INC R4
 JUMP find1_compare
find1_match:
 MOVI R4, 0x46C8
 MOVI R5, 1
 STB [R4], R5
find1_done:
 MOVI R3, 17024
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find2_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find2_done
 MOVI R5, 2
 STB [R4], R5
 JUMP find2_done
find2_used:
 INC R3
 MOVI R4, 0
find2_pointer:
 CMP R4, R1
 JZ find2_compare
 INC R4
 JUMP find2_pointer
find2_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find2_done
 MOVI R7, 0
 CMP R5, R7
 JZ find2_match
 INC R3
 INC R4
 JUMP find2_compare
find2_match:
 MOVI R4, 0x46C8
 MOVI R5, 2
 STB [R4], R5
find2_done:
 MOVI R3, 17088
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find3_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find3_done
 MOVI R5, 3
 STB [R4], R5
 JUMP find3_done
find3_used:
 INC R3
 MOVI R4, 0
find3_pointer:
 CMP R4, R1
 JZ find3_compare
 INC R4
 JUMP find3_pointer
find3_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find3_done
 MOVI R7, 0
 CMP R5, R7
 JZ find3_match
 INC R3
 INC R4
 JUMP find3_compare
find3_match:
 MOVI R4, 0x46C8
 MOVI R5, 3
 STB [R4], R5
find3_done:
 MOVI R3, 17152
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find4_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find4_done
 MOVI R5, 4
 STB [R4], R5
 JUMP find4_done
find4_used:
 INC R3
 MOVI R4, 0
find4_pointer:
 CMP R4, R1
 JZ find4_compare
 INC R4
 JUMP find4_pointer
find4_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find4_done
 MOVI R7, 0
 CMP R5, R7
 JZ find4_match
 INC R3
 INC R4
 JUMP find4_compare
find4_match:
 MOVI R4, 0x46C8
 MOVI R5, 4
 STB [R4], R5
find4_done:
 MOVI R3, 17216
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find5_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find5_done
 MOVI R5, 5
 STB [R4], R5
 JUMP find5_done
find5_used:
 INC R3
 MOVI R4, 0
find5_pointer:
 CMP R4, R1
 JZ find5_compare
 INC R4
 JUMP find5_pointer
find5_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find5_done
 MOVI R7, 0
 CMP R5, R7
 JZ find5_match
 INC R3
 INC R4
 JUMP find5_compare
find5_match:
 MOVI R4, 0x46C8
 MOVI R5, 5
 STB [R4], R5
find5_done:
 MOVI R3, 17280
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find6_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find6_done
 MOVI R5, 6
 STB [R4], R5
 JUMP find6_done
find6_used:
 INC R3
 MOVI R4, 0
find6_pointer:
 CMP R4, R1
 JZ find6_compare
 INC R4
 JUMP find6_pointer
find6_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find6_done
 MOVI R7, 0
 CMP R5, R7
 JZ find6_match
 INC R3
 INC R4
 JUMP find6_compare
find6_match:
 MOVI R4, 0x46C8
 MOVI R5, 6
 STB [R4], R5
find6_done:
 MOVI R3, 17344
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find7_used
 MOVI R4, 0x46C0
 LDB R5, [R4]
 MOVI R6, 8
 CMP R5, R6
 JNZ find7_done
 MOVI R5, 7
 STB [R4], R5
 JUMP find7_done
find7_used:
 INC R3
 MOVI R4, 0
find7_pointer:
 CMP R4, R1
 JZ find7_compare
 INC R4
 JUMP find7_pointer
find7_compare:
 LDB R5, [R3]
 LDB R6, [R4]
 CMP R5, R6
 JNZ find7_done
 MOVI R7, 0
 CMP R5, R7
 JZ find7_match
 INC R3
 INC R4
 JUMP find7_compare
find7_match:
 MOVI R4, 0x46C8
 MOVI R5, 7
 STB [R4], R5
find7_done:
 MOVI R4, 0x46C8
 LDB R0, [R4]
find_return:
 MOVI R4, 0x46C0
 LDB R3, [R4]
 RET
fs_put:
 MOVI R3, 0
 JUMP fs_enter
fs_get:
 MOVI R3, 1
 JUMP fs_enter
fs_remove:
 MOVI R3, 2
fs_enter:
 MOVI R4, 0x4698
 STB [R4], R3
 MOVI R4, 2
 CMP R3, R4
 JZ fs_save_name
 MOVI R3, 0
fs_check_length:
 CMP R3, R2
 JZ fs_valid_length
 MOVI R4, 512
 CMP R3, R4
 JZ fs_early_failed
 INC R3
 JUMP fs_check_length
fs_valid_length:
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 0
buffer_save:
 CMP R3, R0
 JZ buffer_saved
 INC R3
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ buffer_save
 MOVI R4, 0
 INC R5
 CMP R5, R7
 JNZ buffer_save
 MOVI R5, 0
 INC R6
 JUMP buffer_save
buffer_saved:
 MOVI R7, 18048
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 0
capacity_save:
 CMP R3, R2
 JZ capacity_saved
 INC R3
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ capacity_save
 MOVI R4, 0
 INC R5
 CMP R5, R7
 JNZ capacity_save
 MOVI R5, 0
 INC R6
 JUMP capacity_save
capacity_saved:
 MOVI R7, 18056
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
fs_save_name:
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 0
name_save:
 CMP R3, R1
 JZ name_saved
 INC R3
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ name_save
 MOVI R4, 0
 INC R5
 CMP R5, R7
 JNZ name_save
 MOVI R5, 0
 INC R6
 JUMP name_save
name_saved:
 MOVI R7, 18052
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
 CALLI validate_fs_name
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 CALLI fs_mount
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R1, 0
 MOVI R7, 18054
 LDB R6, [R7]
 MOVI R5, 0
lookup_high:
 CMP R5, R6
 JZ lookup_middle_start
 MOVI R4, 0
lookup_high_byte:
 INC R1
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ lookup_high_byte
 INC R5
 JUMP lookup_high
lookup_middle_start:
 MOVI R7, 18053
 LDB R6, [R7]
 MOVI R5, 0
lookup_middle:
 CMP R5, R6
 JZ lookup_low_start
 MOVI R4, 0
lookup_middle_byte:
 INC R1
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ lookup_middle_byte
 INC R5
 JUMP lookup_middle
lookup_low_start:
 MOVI R7, 18052
 LDB R6, [R7]
 MOVI R5, 0
lookup_low:
 CMP R5, R6
 JZ lookup_loaded
 INC R1
 INC R5
 JUMP lookup_low
lookup_loaded:
 CALLI find_fs_entry
 MOVI R4, 0x469C
 STB [R4], R3
 MOVI R3, 0x468C
 STB [R3], R0
 MOVI R4, 0x4698
 LDB R3, [R4]
 MOVI R4, 0
 CMP R3, R4
 JNZ fs_get_found
 MOVI R3, 8
 CMP R0, R3
 JNZ fs_slot_chosen
 MOVI R3, 0x469C
 LDB R4, [R3]
 MOVI R3, 0x468C
 STB [R3], R4
 MOVI R3, 8
 CMP R4, R3
 JZ fs_failed
 JUMP fs_slot_chosen
fs_get_found:
 MOVI R3, 8
 CMP R0, R3
 JZ fs_failed
fs_slot_chosen:
 MOVI R7, 0x468C
 LDB R3, [R7]
 MOVI R0, 0x4200
 MOVI R4, 0
fs_entry_slot:
 CMP R4, R3
 JZ fs_entry_ready
 MOVI R5, 0
fs_entry_stride:
 INC R0
 INC R5
 MOVI R6, 64
 CMP R5, R6
 JNZ fs_entry_stride
 INC R4
 JUMP fs_entry_slot
fs_entry_ready:
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 0
entry_save:
 CMP R3, R0
 JZ entry_saved
 INC R3
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ entry_save
 MOVI R4, 0
 INC R5
 CMP R5, R7
 JNZ entry_save
 MOVI R5, 0
 INC R6
 JUMP entry_save
entry_saved:
 MOVI R7, 18064
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
 MOVI R7, 0x4698
 LDB R3, [R7]
 MOVI R4, 2
 CMP R3, R4
 JZ remove_body
 MOVI R4, 0
 CMP R3, R4
 JZ put_body
 JUMP get_body
put_body:
 MOVI R0, 0
 MOVI R1, 0x4400
 MOVI R3, 0x4600
put_zero:
 STB [R1], R0
 INC R1
 CMP R1, R3
 JNZ put_zero
 MOVI R0, 0
 MOVI R7, 18050
 LDB R6, [R7]
 MOVI R5, 0
put_source_high:
 CMP R5, R6
 JZ put_source_middle_start
 MOVI R4, 0
put_source_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_source_high_byte
 INC R5
 JUMP put_source_high
put_source_middle_start:
 MOVI R7, 18049
 LDB R6, [R7]
 MOVI R5, 0
put_source_middle:
 CMP R5, R6
 JZ put_source_low_start
 MOVI R4, 0
put_source_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_source_middle_byte
 INC R5
 JUMP put_source_middle
put_source_low_start:
 MOVI R7, 18048
 LDB R6, [R7]
 MOVI R5, 0
put_source_low:
 CMP R5, R6
 JZ put_source_loaded
 INC R0
 INC R5
 JUMP put_source_low
put_source_loaded:
 MOVI R2, 0
 MOVI R7, 18058
 LDB R6, [R7]
 MOVI R5, 0
put_length_high:
 CMP R5, R6
 JZ put_length_middle_start
 MOVI R4, 0
put_length_high_byte:
 INC R2
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_length_high_byte
 INC R5
 JUMP put_length_high
put_length_middle_start:
 MOVI R7, 18057
 LDB R6, [R7]
 MOVI R5, 0
put_length_middle:
 CMP R5, R6
 JZ put_length_low_start
 MOVI R4, 0
put_length_middle_byte:
 INC R2
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_length_middle_byte
 INC R5
 JUMP put_length_middle
put_length_low_start:
 MOVI R7, 18056
 LDB R6, [R7]
 MOVI R5, 0
put_length_low:
 CMP R5, R6
 JZ put_length_loaded
 INC R2
 INC R5
 JUMP put_length_low
put_length_loaded:
 MOVI R1, 0x4400
 MOVI R3, 0
put_copy:
 CMP R3, R2
 JZ put_write
 LDB R4, [R0]
 STB [R1], R4
 INC R0
 INC R1
 INC R3
 JUMP put_copy
put_write:
 MOVI R7, 0x468C
 LDB R1, [R7]
 INC R1
 INC R1
 MOVI R0, 0x4400
 SYSCALL 15
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R0, 0
 MOVI R7, 18066
 LDB R6, [R7]
 MOVI R5, 0
put_entry_high:
 CMP R5, R6
 JZ put_entry_middle_start
 MOVI R4, 0
put_entry_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_entry_high_byte
 INC R5
 JUMP put_entry_high
put_entry_middle_start:
 MOVI R7, 18065
 LDB R6, [R7]
 MOVI R5, 0
put_entry_middle:
 CMP R5, R6
 JZ put_entry_low_start
 MOVI R4, 0
put_entry_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_entry_middle_byte
 INC R5
 JUMP put_entry_middle
put_entry_low_start:
 MOVI R7, 18064
 LDB R6, [R7]
 MOVI R5, 0
put_entry_low:
 CMP R5, R6
 JZ put_entry_loaded
 INC R0
 INC R5
 JUMP put_entry_low
put_entry_loaded:
 MOVI R1, 0
 MOVI R3, 0
put_clear_entry:
 STB [R0], R1
 INC R0
 INC R3
 MOVI R4, 64
 CMP R3, R4
 JNZ put_clear_entry
 MOVI R0, 0
 MOVI R7, 18066
 LDB R6, [R7]
 MOVI R5, 0
put_entry_again_high:
 CMP R5, R6
 JZ put_entry_again_middle_start
 MOVI R4, 0
put_entry_again_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_entry_again_high_byte
 INC R5
 JUMP put_entry_again_high
put_entry_again_middle_start:
 MOVI R7, 18065
 LDB R6, [R7]
 MOVI R5, 0
put_entry_again_middle:
 CMP R5, R6
 JZ put_entry_again_low_start
 MOVI R4, 0
put_entry_again_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_entry_again_middle_byte
 INC R5
 JUMP put_entry_again_middle
put_entry_again_low_start:
 MOVI R7, 18064
 LDB R6, [R7]
 MOVI R5, 0
put_entry_again_low:
 CMP R5, R6
 JZ put_entry_again_loaded
 INC R0
 INC R5
 JUMP put_entry_again_low
put_entry_again_loaded:
 MOVI R3, 1
 STB [R0], R3
 INC R0
 MOVI R1, 0
 MOVI R7, 18054
 LDB R6, [R7]
 MOVI R5, 0
put_name_high:
 CMP R5, R6
 JZ put_name_middle_start
 MOVI R4, 0
put_name_high_byte:
 INC R1
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_name_high_byte
 INC R5
 JUMP put_name_high
put_name_middle_start:
 MOVI R7, 18053
 LDB R6, [R7]
 MOVI R5, 0
put_name_middle:
 CMP R5, R6
 JZ put_name_low_start
 MOVI R4, 0
put_name_middle_byte:
 INC R1
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_name_middle_byte
 INC R5
 JUMP put_name_middle
put_name_low_start:
 MOVI R7, 18052
 LDB R6, [R7]
 MOVI R5, 0
put_name_low:
 CMP R5, R6
 JZ put_name_loaded
 INC R1
 INC R5
 JUMP put_name_low
put_name_loaded:
put_name_copy:
 LDB R3, [R1]
 MOVI R4, 0
 CMP R3, R4
 JZ put_set_length
 STB [R0], R3
 INC R0
 INC R1
 JUMP put_name_copy
put_set_length:
 MOVI R0, 0
 MOVI R7, 18066
 LDB R6, [R7]
 MOVI R5, 0
put_length_entry_high:
 CMP R5, R6
 JZ put_length_entry_middle_start
 MOVI R4, 0
put_length_entry_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_length_entry_high_byte
 INC R5
 JUMP put_length_entry_high
put_length_entry_middle_start:
 MOVI R7, 18065
 LDB R6, [R7]
 MOVI R5, 0
put_length_entry_middle:
 CMP R5, R6
 JZ put_length_entry_low_start
 MOVI R4, 0
put_length_entry_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_length_entry_middle_byte
 INC R5
 JUMP put_length_entry_middle
put_length_entry_low_start:
 MOVI R7, 18064
 LDB R6, [R7]
 MOVI R5, 0
put_length_entry_low:
 CMP R5, R6
 JZ put_length_entry_loaded
 INC R0
 INC R5
 JUMP put_length_entry_low
put_length_entry_loaded:
 MOVI R3, 0
put_length_offset:
 INC R0
 INC R3
 MOVI R4, 33
 CMP R3, R4
 JNZ put_length_offset
 MOVI R7, 0x4689
 LDB R3, [R7]
 STB [R0], R3
 INC R0
 MOVI R7, 0x4688
 LDB R3, [R7]
 STB [R0], R3
 JUMP fs_directory_write
get_body:
 MOVI R0, 0
 MOVI R7, 18066
 LDB R6, [R7]
 MOVI R5, 0
get_entry_high:
 CMP R5, R6
 JZ get_entry_middle_start
 MOVI R4, 0
get_entry_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ get_entry_high_byte
 INC R5
 JUMP get_entry_high
get_entry_middle_start:
 MOVI R7, 18065
 LDB R6, [R7]
 MOVI R5, 0
get_entry_middle:
 CMP R5, R6
 JZ get_entry_low_start
 MOVI R4, 0
get_entry_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ get_entry_middle_byte
 INC R5
 JUMP get_entry_middle
get_entry_low_start:
 MOVI R7, 18064
 LDB R6, [R7]
 MOVI R5, 0
get_entry_low:
 CMP R5, R6
 JZ get_entry_loaded
 INC R0
 INC R5
 JUMP get_entry_low
get_entry_loaded:
 MOVI R3, 0
get_length_offset:
 INC R0
 INC R3
 MOVI R4, 33
 CMP R3, R4
 JNZ get_length_offset
 LDB R3, [R0]
 MOVI R7, 0x4695
 STB [R7], R3
 INC R0
 LDB R3, [R0]
 MOVI R7, 0x4694
 STB [R7], R3
 MOVI R3, 0
 MOVI R7, 0x4696
 STB [R7], R3
 INC R7
 STB [R7], R3
 MOVI R0, 0
 MOVI R7, 18070
 LDB R6, [R7]
 MOVI R5, 0
get_actual_high:
 CMP R5, R6
 JZ get_actual_middle_start
 MOVI R4, 0
get_actual_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ get_actual_high_byte
 INC R5
 JUMP get_actual_high
get_actual_middle_start:
 MOVI R7, 18069
 LDB R6, [R7]
 MOVI R5, 0
get_actual_middle:
 CMP R5, R6
 JZ get_actual_low_start
 MOVI R4, 0
get_actual_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ get_actual_middle_byte
 INC R5
 JUMP get_actual_middle
get_actual_low_start:
 MOVI R7, 18068
 LDB R6, [R7]
 MOVI R5, 0
get_actual_low:
 CMP R5, R6
 JZ get_actual_loaded
 INC R0
 INC R5
 JUMP get_actual_low
get_actual_loaded:
 MOVI R2, 0
 MOVI R7, 18058
 LDB R6, [R7]
 MOVI R5, 0
get_capacity_high:
 CMP R5, R6
 JZ get_capacity_middle_start
 MOVI R4, 0
get_capacity_high_byte:
 INC R2
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ get_capacity_high_byte
 INC R5
 JUMP get_capacity_high
get_capacity_middle_start:
 MOVI R7, 18057
 LDB R6, [R7]
 MOVI R5, 0
get_capacity_middle:
 CMP R5, R6
 JZ get_capacity_low_start
 MOVI R4, 0
get_capacity_middle_byte:
 INC R2
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ get_capacity_middle_byte
 INC R5
 JUMP get_capacity_middle
get_capacity_low_start:
 MOVI R7, 18056
 LDB R6, [R7]
 MOVI R5, 0
get_capacity_low:
 CMP R5, R6
 JZ get_capacity_loaded
 INC R2
 INC R5
 JUMP get_capacity_low
get_capacity_loaded:
 MOVI R3, 0
get_capacity_check:
 CMP R3, R0
 JZ get_read
 CMP R3, R2
 JZ fs_failed
 INC R3
 JUMP get_capacity_check
get_read:
 MOVI R7, 0x468C
 LDB R1, [R7]
 INC R1
 INC R1
 MOVI R0, 0x4400
 SYSCALL 14
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R2, 0
 MOVI R7, 18070
 LDB R6, [R7]
 MOVI R5, 0
get_padding_length_high:
 CMP R5, R6
 JZ get_padding_length_middle_start
 MOVI R4, 0
get_padding_length_high_byte:
 INC R2
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ get_padding_length_high_byte
 INC R5
 JUMP get_padding_length_high
get_padding_length_middle_start:
 MOVI R7, 18069
 LDB R6, [R7]
 MOVI R5, 0
get_padding_length_middle:
 CMP R5, R6
 JZ get_padding_length_low_start
 MOVI R4, 0
get_padding_length_middle_byte:
 INC R2
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ get_padding_length_middle_byte
 INC R5
 JUMP get_padding_length_middle
get_padding_length_low_start:
 MOVI R7, 18068
 LDB R6, [R7]
 MOVI R5, 0
get_padding_length_low:
 CMP R5, R6
 JZ get_padding_length_loaded
 INC R2
 INC R5
 JUMP get_padding_length_low
get_padding_length_loaded:
 MOVI R1, 0x4400
 MOVI R3, 0
get_skip_data:
 CMP R3, R2
 JZ get_padding
 INC R1
 INC R3
 JUMP get_skip_data
get_padding:
 MOVI R3, 0x4600
 CMP R1, R3
 JZ get_commit
 LDB R4, [R1]
 MOVI R3, 0
 CMP R4, R3
 JNZ fs_failed
 INC R1
 JUMP get_padding
get_commit:
 MOVI R0, 0
 MOVI R7, 18050
 LDB R6, [R7]
 MOVI R5, 0
get_destination_high:
 CMP R5, R6
 JZ get_destination_middle_start
 MOVI R4, 0
get_destination_high_byte:
 INC R0
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ get_destination_high_byte
 INC R5
 JUMP get_destination_high
get_destination_middle_start:
 MOVI R7, 18049
 LDB R6, [R7]
 MOVI R5, 0
get_destination_middle:
 CMP R5, R6
 JZ get_destination_low_start
 MOVI R4, 0
get_destination_middle_byte:
 INC R0
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ get_destination_middle_byte
 INC R5
 JUMP get_destination_middle
get_destination_low_start:
 MOVI R7, 18048
 LDB R6, [R7]
 MOVI R5, 0
get_destination_low:
 CMP R5, R6
 JZ get_destination_loaded
 INC R0
 INC R5
 JUMP get_destination_low
get_destination_loaded:
 MOVI R1, 0x4400
 MOVI R3, 0
get_copy:
 CMP R3, R2
 JZ fs_success
 LDB R4, [R1]
 STB [R0], R4
 INC R0
 INC R1
 INC R3
 JUMP get_copy
remove_body:
 ; R2 is never assigned on any remove path, including all helpers.
 MOVI R3, 0
 MOVI R4, 0
remove_clear:
 STB [R0], R3
 INC R0
 INC R4
 MOVI R5, 64
 CMP R4, R5
 JNZ remove_clear
fs_directory_write:
 MOVI R0, 0x4200
 MOVI R1, 1
 SYSCALL 15
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R7, 0x4698
 LDB R3, [R7]
 MOVI R4, 2
 CMP R3, R4
 JZ fs_success
 MOVI R2, 0
 MOVI R7, 18058
 LDB R6, [R7]
 MOVI R5, 0
put_restore_high:
 CMP R5, R6
 JZ put_restore_middle_start
 MOVI R4, 0
put_restore_high_byte:
 INC R2
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ put_restore_high_byte
 INC R5
 JUMP put_restore_high
put_restore_middle_start:
 MOVI R7, 18057
 LDB R6, [R7]
 MOVI R5, 0
put_restore_middle:
 CMP R5, R6
 JZ put_restore_low_start
 MOVI R4, 0
put_restore_middle_byte:
 INC R2
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ put_restore_middle_byte
 INC R5
 JUMP put_restore_middle
put_restore_low_start:
 MOVI R7, 18056
 LDB R6, [R7]
 MOVI R5, 0
put_restore_low:
 CMP R5, R6
 JZ put_restore_loaded
 INC R2
 INC R5
 JUMP put_restore_low
put_restore_loaded:
fs_success:
 MOVI R0, 0
 RET
fs_failed:
 MOVI R7, 0x4698
 LDB R3, [R7]
 MOVI R4, 2
 CMP R3, R4
 JZ fs_early_failed
 MOVI R2, 0
 MOVI R7, 18058
 LDB R6, [R7]
 MOVI R5, 0
failed_restore_high:
 CMP R5, R6
 JZ failed_restore_middle_start
 MOVI R4, 0
failed_restore_high_byte:
 INC R2
 INC R4
 MOVI R7, 65536
 CMP R4, R7
 JNZ failed_restore_high_byte
 INC R5
 JUMP failed_restore_high
failed_restore_middle_start:
 MOVI R7, 18057
 LDB R6, [R7]
 MOVI R5, 0
failed_restore_middle:
 CMP R5, R6
 JZ failed_restore_low_start
 MOVI R4, 0
failed_restore_middle_byte:
 INC R2
 INC R4
 MOVI R7, 256
 CMP R4, R7
 JNZ failed_restore_middle_byte
 INC R5
 JUMP failed_restore_middle
failed_restore_low_start:
 MOVI R7, 18056
 LDB R6, [R7]
 MOVI R5, 0
failed_restore_low:
 CMP R5, R6
 JZ failed_restore_loaded
 INC R2
 INC R5
 JUMP failed_restore_low
failed_restore_loaded:
fs_early_failed:
 MOVI R0, 1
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
 .string "help: show commands\nmkfs YES: erase disk and initialize filesystem\nls: list names and lengths\nput name [text]: save one line\nget name: show one line\nrm name: remove a file\nquit: exit\n"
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
 .string "Goodbye from fs console\n"
name_first:
 .string "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
name_rest:
 .string "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
invalid_name_text:
 .string "Invalid name.\n"
too_long_text:
 .string "Text too long.\n"
save_failed_text:
 .string "Save failed.\n"
load_failed_text:
 .string "Load failed.\n"
remove_failed_text:
 .string "Remove failed.\n"
invalid_text_text:
 .string "Invalid text.\n"
saved_text:
 .string "Saved.\n"
removed_text:
 .string "Removed.\n"
