; D4/D5 main-level recovery control. Enter with JUMP; recovery_done is the caller exit.
; All helper registers/flags scratch. Fixed D5 words only; no stack data.
.align 4
recovery_dispatch:
MOVI R1, classify_word_3
CALLI recovery_matches_command
MOVI R6, 0x0
CMP R0, R6
JZ recovery_input_3
MOVI R1, classify_word_5
CALLI recovery_matches_command
MOVI R6, 0x0
CMP R0, R6
JZ recovery_input_5
MOVI R1, classify_word_6
CALLI recovery_matches_command
MOVI R6, 0x0
CMP R0, R6
JZ recovery_input_6
MOVI R1, classify_word_7
CALLI recovery_matches_command
MOVI R6, 0x0
CMP R0, R6
JZ recovery_input_7
CALLI clear_confirmation
JUMP recovery_done
recovery_input_3:
CALLI prepare_management_input
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_refused_3
JUMP recovery_operation_3
recovery_refused_3:
MOVI R0, recovery_string_0
SYSCALL 1
JUMP recovery_done
recovery_input_5:
CALLI prepare_management_input
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_refused_5
JUMP recovery_operation_5
recovery_refused_5:
MOVI R0, recovery_string_1
SYSCALL 1
JUMP recovery_done
recovery_input_6:
CALLI prepare_management_input
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_refused_6
JUMP recovery_operation_6
recovery_refused_6:
MOVI R0, recovery_string_2
SYSCALL 1
JUMP recovery_done
recovery_input_7:
CALLI prepare_management_input
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_refused_7
JUMP recovery_operation_7
recovery_refused_7:
MOVI R0, recovery_string_3
SYSCALL 1
JUMP recovery_done
recovery_operation_3:
MOVI R0, recovery_string_4
SYSCALL 1
recovery_list_next:
CALLI clear_request
MOVI R1, 0x502c
MOVI R2, 0x5944
MOVI R3, 0x4
CALLI copy_bytes
MOVI R0, 0x5
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x2
CMP R0, R6
JZ recovery_list_end
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_list_bad
MOVI R1, 0x5910
MOVI R2, 0x5040
MOVI R3, 0x11
CALLI copy_bytes
MOVI R1, 0x596c
MOVI R2, 0x502c
MOVI R3, 0x4
CALLI copy_bytes
MOVI R1, 0x5960
MOVI R2, 0x5030
MOVI R3, 0x4
CALLI copy_bytes
CALLI recovery_capture_meta
CALLI recovery_inspect
CALLI recovery_print_record
MOVI R7, 0x502f
LDB R0, [R7]
MOVI R6, 0x41
CMP R0, R6
JZ recovery_list_bad
JUMP recovery_list_next
recovery_list_end:
MOVI R7, 0x502f
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_list_listed
MOVI R0, recovery_string_5
SYSCALL 1
recovery_list_listed:
MOVI R0, 0x1
MOVI R7, 0x5007
STB [R7], R0
MOVI R0, recovery_string_6
SYSCALL 1
JUMP recovery_done
recovery_list_bad:
MOVI R0, 0x2
MOVI R7, 0x5007
STB [R7], R0
MOVI R0, recovery_string_0
SYSCALL 1
JUMP recovery_done
recovery_operation_5:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0x3
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
CALLI recovery_capture_meta
CALLI recovery_inspect
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_checked_header_5
CALLI recovery_print_confirmation
recovery_checked_header_5:
JUMP recovery_text
recovery_operation_6:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0x3
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
CALLI recovery_capture_meta
CALLI recovery_inspect
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_checked_header_6
CALLI recovery_print_confirmation
recovery_checked_header_6:
JUMP recovery_disk
recovery_operation_7:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0x3
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
CALLI recovery_capture_meta
CALLI recovery_inspect
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_checked_header_7
CALLI recovery_print_confirmation
recovery_checked_header_7:
JUMP recovery_forget
recovery_text:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0x54
MOVI R7, 0x590a
STB [R7], R0
MOVI R0, 0x2
MOVI R7, 0x590e
STB [R7], R0
MOVI R0, 0x4
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
MOVI R1, 0x5960
MOVI R2, 0x5024
MOVI R3, 0x4
CALLI copy_bytes
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_text_decode
MOVI R0, recovery_string_7
SYSCALL 1
MOVI R0, 0x5921
SYSCALL 1
MOVI R0, recovery_string_8
SYSCALL 1
recovery_text_decode:
MOVI R1, 0x5024
CALLI recovery_read_length
CALLI decode_lines
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
MOVI R7, 0x50c0
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_text_protected
MOVI R7, 0x5991
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_unprotected
CALLI encode_lines
CALLI recovery_save_length
MOVI R4, 0x5980
CALLI recovery_id_request
; BE transfer address 0x00006400 (FS data scratch).
MOVI R0, 0x64
MOVI R7, 0x590a
STB [R7], R0
MOVI R0, 0x2
MOVI R7, 0x590e
STB [R7], R0
MOVI R0, 0x4
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_backup_unavailable
MOVI R1, 0x5960
MOVI R2, 0x5028
MOVI R3, 0x4
CALLI copy_bytes
CALLI recovery_compare_protection
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_unprotected
recovery_text_protected:
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_text_confirm
CALLI commit_lines
MOVI R0, 0x1
MOVI R7, 0x5007
STB [R7], R0
MOVI R0, recovery_string_9
SYSCALL 1
JUMP recovery_done
recovery_text_confirm:
MOVI R0, recovery_string_10
SYSCALL 1
CALLI print_line_count
MOVI R0, recovery_string_11
SYSCALL 1
MOVI R7, 0x50c0
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_text_empty
MOVI R0, recovery_string_12
SYSCALL 1
JUMP recovery_arm
recovery_text_empty:
MOVI R0, recovery_string_13
SYSCALL 1
JUMP recovery_arm
recovery_unprotected:
MOVI R0, 0x1
MOVI R7, 0x503f
STB [R7], R0
JUMP recovery_failure
recovery_backup_unavailable:
MOVI R0, 0x2
MOVI R7, 0x503f
STB [R7], R0
JUMP recovery_failure
recovery_disk:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0x9
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_release_failure
CALLI fs_mount
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_release_failure
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0xc
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_release_failure
MOVI R7, 0x596b
LDB R0, [R7]
MOVI R7, 0x5037
STB [R7], R0
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_disk_execute
CALLI recovery_release
MOVI R0, recovery_string_14
SYSCALL 1
MOVI R7, 0x5037
LDB R0, [R7]
MOVI R6, 0x5
CMP R0, R6
JZ recovery_disk_size
MOVI R6, 0x4
CMP R0, R6
JZ recovery_disk_missing
MOVI R0, recovery_string_15
SYSCALL 1
JUMP recovery_arm
recovery_disk_size:
MOVI R0, recovery_string_16
SYSCALL 1
JUMP recovery_failure
recovery_disk_missing:
MOVI R0, recovery_string_17
SYSCALL 1
JUMP recovery_arm
recovery_disk_execute:
MOVI R7, 0x5037
LDB R0, [R7]
MOVI R6, 0x5
CMP R0, R6
JZ recovery_release_failure
CALLI clear_request
MOVI R0, 0x1
MOVI R1, 0x5900
SYSCALL 16
CALLI recovery_primary
MOVI R1, 0x5910
MOVI R2, 0x59a4
MOVI R3, 0x11
CALLI copy_bytes
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_disk_finish
MOVI R4, 0x59a4
CALLI recovery_id_request
MOVI R0, 0xa
MOVI R1, 0x5900
SYSCALL 16
CALLI recovery_primary
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_disk_finish
MOVI R4, 0x59a4
CALLI recovery_id_request
MOVI R0, 0xb
MOVI R1, 0x5900
SYSCALL 16
CALLI recovery_primary
recovery_disk_finish:
MOVI R0, 0x0
MOVI R7, 0x501f
STB [R7], R0
MOVI R7, 0x59a4
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_disk_released
MOVI R4, 0x59a4
CALLI recovery_id_request
MOVI R0, 0x3
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_disk_released
CALLI recovery_capture_meta
recovery_disk_released:
CALLI recovery_release
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_disk_success
MOVI R6, 0x8
CMP R0, R6
JZ recovery_disk_uncertain
MOVI R0, recovery_string_2
SYSCALL 1
JUMP recovery_disk_id
recovery_disk_success:
MOVI R0, recovery_string_18
SYSCALL 1
JUMP recovery_disk_id
recovery_disk_uncertain:
MOVI R0, recovery_string_19
SYSCALL 1
recovery_disk_id:
MOVI R0, recovery_string_20
SYSCALL 1
MOVI R7, 0x59a4
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_disk_none
MOVI R0, 0x59a4
SYSCALL 1
JUMP recovery_disk_before
recovery_disk_none:
MOVI R0, recovery_string_21
SYSCALL 1
recovery_disk_before:
MOVI R0, recovery_string_22
SYSCALL 1
MOVI R7, 0x501f
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_before_unknown
MOVI R7, 0x5013
LDB R2, [R7]
MOVI R3, 0x4
CALLI recovery_state_digit
MOVI R6, 0x1
CMP R2, R6
JZ recovery_before_valid
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_before_unknown
MOVI R7, 0x5037
LDB R0, [R7]
MOVI R6, 0x4
CMP R0, R6
JZ recovery_before_missing
recovery_before_unknown:
MOVI R0, recovery_string_23
SYSCALL 1
JUMP recovery_disk_cleanup
recovery_before_valid:
MOVI R0, recovery_string_24
SYSCALL 1
JUMP recovery_disk_cleanup
recovery_before_missing:
MOVI R0, recovery_string_25
SYSCALL 1
recovery_disk_cleanup:
CALLI recovery_cleanup_notice
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x8
CMP R0, R6
JNZ recovery_disk_full
MOVI R0, recovery_string_26
SYSCALL 1
recovery_disk_full:
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x3
CMP R0, R6
JNZ recovery_disk_kept
MOVI R0, recovery_string_27
SYSCALL 1
recovery_disk_kept:
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_complete
MOVI R0, recovery_string_28
SYSCALL 1
JUMP recovery_complete
recovery_forget:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0xd
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_failure
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_forget_execute
MOVI R0, recovery_string_29
SYSCALL 1
JUMP recovery_arm
recovery_forget_execute:
MOVI R1, 0x5040
MOVI R2, 0x5980
MOVI R3, 0x11
CALLI recovery_equal
MOVI R6, 0x0
CMP R0, R6
JNZ recovery_delete
MOVI R0, 0x0
MOVI R7, 0x5991
STB [R7], R0
recovery_delete:
MOVI R4, 0x5040
CALLI recovery_id_request
MOVI R0, 0xe
MOVI R1, 0x5900
SYSCALL 16
CALLI recovery_primary
MOVI R7, 0x596b
LDB R0, [R7]
MOVI R7, 0x503f
STB [R7], R0
CALLI recovery_release
MOVI R7, 0x500b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_forgotten
MOVI R6, 0x8
CMP R0, R6
JZ recovery_forget_uncertain
MOVI R0, recovery_string_3
SYSCALL 1
JUMP recovery_partial
recovery_forget_uncertain:
MOVI R0, recovery_string_30
SYSCALL 1
MOVI R0, recovery_string_26
SYSCALL 1
JUMP recovery_partial
recovery_forgotten:
MOVI R0, recovery_string_31
SYSCALL 1
JUMP recovery_done
recovery_partial:
MOVI R7, 0x503f
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_done
MOVI R0, recovery_string_32
SYSCALL 1
MOVI R0, 0x5040
SYSCALL 1
MOVI R0, recovery_string_8
SYSCALL 1
JUMP recovery_done
recovery_release_failure:
CALLI recovery_release
JUMP recovery_failure
recovery_failure:
MOVI R0, 0x2
MOVI R7, 0x5007
STB [R7], R0
MOVI R7, 0x5003
LDB R0, [R7]
MOVI R6, 0x5
CMP R0, R6
JZ recovery_text_failed
MOVI R6, 0x6
CMP R0, R6
JZ recovery_disk_failed
MOVI R0, recovery_string_3
SYSCALL 1
JUMP recovery_done
recovery_disk_failed:
MOVI R0, recovery_string_2
SYSCALL 1
MOVI R7, 0x503b
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_done
MOVI R0, recovery_string_33
SYSCALL 1
JUMP recovery_done
recovery_text_failed:
MOVI R0, recovery_string_1
SYSCALL 1
MOVI R7, 0x503f
LDB R0, [R7]
MOVI R6, 0x1
CMP R0, R6
JZ recovery_need_backup
MOVI R6, 0x2
CMP R0, R6
JZ recovery_backup_bad
JUMP recovery_done
recovery_need_backup:
MOVI R0, recovery_string_34
SYSCALL 1
JUMP recovery_done
recovery_backup_bad:
MOVI R0, recovery_string_35
SYSCALL 1
JUMP recovery_done
recovery_arm:
MOVI R0, 0x4
MOVI R7, 0x5007
STB [R7], R0
MOVI R0, recovery_string_36
SYSCALL 1
CALLI recovery_print_command
MOVI R0, recovery_string_37
SYSCALL 1
MOVI R0, 0x5040
SYSCALL 1
MOVI R0, recovery_string_38
SYSCALL 1
MOVI R7, 0x5003
LDB R0, [R7]
MOVI R1, 0x1
MOVI R6, 0x5
CMP R0, R6
JZ recovery_arm_kind
MOVI R1, 0x2
MOVI R6, 0x6
CMP R0, R6
JZ recovery_arm_kind
MOVI R1, 0x3
recovery_arm_kind:
MOVI R2, 0x5040
CALLI arm_confirmation
JUMP recovery_done
recovery_complete:
MOVI R0, 0x0
MOVI R7, 0x59a4
STB [R7], R0
JUMP recovery_done
recovery_id_request:
MOVI R1, 0x5900
MOVI R2, 0x5980
MOVI R0, 0
recovery_id_zero:
STB [R1], R0
INC R1
CMP R1, R2
JNZ recovery_id_zero
MOVI R1, 0x5903
MOVI R0, 1
STB [R1], R0
MOVI R1, 0x5910
MOVI R2, 0x5921
recovery_id_copy:
LDB R0, [R4]
STB [R1], R0
INC R4
INC R1
CMP R1, R2
JNZ recovery_id_copy
RET
recovery_release:
MOVI R1, 0x5900
MOVI R2, 0x5980
MOVI R0, 0
recovery_release_zero:
STB [R1], R0
INC R1
CMP R1, R2
JNZ recovery_release_zero
MOVI R1, 0x5903
MOVI R0, 1
STB [R1], R0
MOVI R0, 0x8
MOVI R1, 0x5900
SYSCALL 16
RET
recovery_primary:
MOVI R7, 0x500b
STB [R7], R0
MOVI R2, 0x1
MOVI R6, 0x0
CMP R0, R6
JZ recovery_primary_category
MOVI R2, 0x2
MOVI R6, 0x8
CMP R0, R6
JNZ recovery_primary_category
MOVI R2, 0x3
recovery_primary_category:
MOVI R7, 0x5007
STB [R7], R2
MOVI R1, 0x5974
MOVI R2, 0x500c
MOVI R3, 0x5010
recovery_primary_stage:
LDB R4, [R1]
STB [R2], R4
INC R1
INC R2
CMP R2, R3
JNZ recovery_primary_stage
RET
recovery_capture_meta:
MOVI R1, 0x5964
MOVI R2, 0x5010
MOVI R3, 0x5018
recovery_capture_words:
LDB R0, [R1]
STB [R2], R0
INC R1
INC R2
CMP R2, R3
JNZ recovery_capture_words
MOVI R1, 0x5921
MOVI R2, 0x5054
MOVI R3, 0x5074
recovery_capture_name:
LDB R0, [R1]
STB [R2], R0
INC R1
INC R2
CMP R2, R3
JNZ recovery_capture_name
MOVI R0, 0x1
MOVI R7, 0x501f
STB [R7], R0
RET
recovery_inspect:
MOVI R1, 0x5900
MOVI R2, 0x5980
MOVI R0, 0
recovery_inspect_zero:
STB [R1], R0
INC R1
CMP R1, R2
JNZ recovery_inspect_zero
MOVI R0, 0x1
MOVI R7, 0x5903
STB [R7], R0
MOVI R1, 0x5040
MOVI R2, 0x5910
MOVI R3, 0x5921
recovery_inspect_id:
LDB R0, [R1]
STB [R2], R0
INC R1
INC R2
CMP R2, R3
JNZ recovery_inspect_id
MOVI R0, 0xc
MOVI R1, 0x5900
SYSCALL 16
MOVI R6, 0x0
CMP R0, R6
JZ recovery_inspect_good
MOVI R0, 0x6
MOVI R7, 0x501b
STB [R7], R0
RET
recovery_inspect_good:
MOVI R7, 0x596b
LDB R0, [R7]
MOVI R7, 0x501b
STB [R7], R0
RET
recovery_save_length:
MOVI R1, 0x5023
STB [R1], R2
MOVI R3, 0x0
MOVI R4, 0x0
MOVI R5, 0x0
MOVI R6, 0x100
recovery_save_length_loop:
CMP R3, R2
JZ recovery_save_length_end
INC R3
INC R4
CMP R4, R6
JNZ recovery_save_length_loop
MOVI R4, 0
INC R5
JUMP recovery_save_length_loop
recovery_save_length_end:
MOVI R1, 0x5022
STB [R1], R5
RET
recovery_read_length:
INC R1
INC R1
LDB R3, [R1]
INC R1
LDB R4, [R1]
MOVI R2, 0
MOVI R5, 0
MOVI R6, 256
recovery_read_high:
CMP R3, R5
JZ recovery_read_low_start
MOVI R7, 0
recovery_read_block:
INC R2
INC R7
CMP R7, R6
JNZ recovery_read_block
INC R5
JUMP recovery_read_high
recovery_read_low_start:
MOVI R5, 0
recovery_read_low:
CMP R4, R5
JZ recovery_read_end
INC R2
INC R5
JUMP recovery_read_low
recovery_read_end:
RET
recovery_compare_protection:
MOVI R1, 0x5020
MOVI R2, 0x5028
MOVI R3, 0x5024
recovery_compare_lengths:
LDB R4, [R1]
LDB R5, [R2]
CMP R4, R5
JNZ recovery_not_equal
INC R1
INC R2
CMP R1, R3
JNZ recovery_compare_lengths
MOVI R1, 0x5400
MOVI R2, 0x6400
MOVI R3, 0
MOVI R4, 0
MOVI R5, 0x5022
LDB R5, [R5]
MOVI R6, 0x5023
LDB R6, [R6]
recovery_compare_payload:
CMP R3, R5
JNZ recovery_compare_byte
CMP R4, R6
JZ recovery_equal_ok
recovery_compare_byte:
LDB R0, [R1]
LDB R7, [R2]
CMP R0, R7
JNZ recovery_not_equal
INC R1
INC R2
INC R4
MOVI R7, 256
CMP R4, R7
JNZ recovery_compare_payload
MOVI R4, 0
INC R3
JUMP recovery_compare_payload
recovery_equal:
MOVI R6, 0
recovery_equal_loop:
CMP R3, R6
JZ recovery_equal_ok
LDB R4, [R1]
LDB R5, [R2]
CMP R4, R5
JNZ recovery_not_equal
INC R1
INC R2
INC R6
JUMP recovery_equal_loop
recovery_equal_ok:
MOVI R0, 0
RET
recovery_not_equal:
MOVI R0, 1
RET
recovery_matches_command:
 MOVI R2, 0x5000
 MOVI R3, 32
recovery_match_leading:
 LDB R0, [R2]
 CMP R0, R3
 JNZ recovery_match_next
 INC R2
 JUMP recovery_match_leading
recovery_match_next:
 LDB R4, [R1]
 MOVI R3, 0
 CMP R4, R3
 JZ recovery_match_end
 LDB R0, [R2]
 CMP R0, R4
 JNZ recovery_match_bad
 INC R1
 INC R2
 JUMP recovery_match_next
recovery_match_end:
 LDB R0, [R2]
 CMP R0, R3
 JZ recovery_match_good
 MOVI R3, 32
 CMP R0, R3
 JNZ recovery_match_bad
recovery_match_good:
 MOVI R0, 0
 RET
recovery_match_bad:
 MOVI R0, 1
 RET
recovery_print_command:
MOVI R7, 0x5003
LDB R2, [R7]
MOVI R0, classify_word_5
MOVI R6, 0x5
CMP R2, R6
JZ recovery_print_command_end
MOVI R0, classify_word_6
MOVI R6, 0x6
CMP R2, R6
JZ recovery_print_command_end
MOVI R0, classify_word_7
recovery_print_command_end:
SYSCALL 1
RET
recovery_print_confirmation:
MOVI R0, recovery_string_39
SYSCALL 1
MOVI R7, 0x5003
LDB R2, [R7]
MOVI R0, classify_word_5
MOVI R6, 0x5
CMP R2, R6
JZ recovery_confirm_command
MOVI R0, classify_word_6
MOVI R6, 0x6
CMP R2, R6
JZ recovery_confirm_command
MOVI R0, classify_word_7
recovery_confirm_command:
SYSCALL 1
MOVI R0, recovery_string_37
SYSCALL 1
MOVI R0, 0x5040
SYSCALL 1
MOVI R0, recovery_string_8
SYSCALL 1
JUMP recovery_print_record
recovery_print_record:
MOVI R0, 0x5040
SYSCALL 1
MOVI R0, recovery_string_40
SYSCALL 1
MOVI R7, 0x5054
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_name_unknown
MOVI R0, 0x5054
SYSCALL 1
JUMP recovery_record_states
recovery_name_unknown:
MOVI R0, recovery_string_41
SYSCALL 1
recovery_record_states:
MOVI R0, recovery_string_42
SYSCALL 1
MOVI R7, 0x5013
LDB R2, [R7]
MOVI R3, 0x0
MOVI R4, 0x0
MOVI R5, 0x0
MOVI R6, 0x1
MOVI R7, 0x4
recovery_digit_0:
CMP R3, R2
JZ recovery_digit_end_0
INC R3
INC R5
CMP R5, R6
JNZ recovery_digit_0
MOVI R5, 0
INC R4
CMP R4, R7
JNZ recovery_digit_0
MOVI R4, 0
JUMP recovery_digit_0
recovery_digit_end_0:
MOVI R6, 0x1
CMP R4, R6
JZ recovery_choice_1_1
MOVI R6, 0x2
CMP R4, R6
JZ recovery_choice_1_2
MOVI R6, 0x3
CMP R4, R6
JZ recovery_choice_1_3
MOVI R0, recovery_string_43
SYSCALL 1
JUMP recovery_choice_end_1
recovery_choice_1_1:
MOVI R0, recovery_string_44
SYSCALL 1
JUMP recovery_choice_end_1
recovery_choice_1_2:
MOVI R0, recovery_string_45
SYSCALL 1
JUMP recovery_choice_end_1
recovery_choice_1_3:
MOVI R0, recovery_string_46
SYSCALL 1
JUMP recovery_choice_end_1
recovery_choice_end_1:
MOVI R0, recovery_string_47
SYSCALL 1
MOVI R7, 0x5013
LDB R2, [R7]
MOVI R3, 0x0
MOVI R4, 0x0
MOVI R5, 0x0
MOVI R6, 0x4
MOVI R7, 0x4
recovery_digit_2:
CMP R3, R2
JZ recovery_digit_end_2
INC R3
INC R5
CMP R5, R6
JNZ recovery_digit_2
MOVI R5, 0
INC R4
CMP R4, R7
JNZ recovery_digit_2
MOVI R4, 0
JUMP recovery_digit_2
recovery_digit_end_2:
MOVI R6, 0x1
CMP R4, R6
JZ recovery_choice_3_1
MOVI R6, 0x2
CMP R4, R6
JZ recovery_choice_3_2
MOVI R6, 0x3
CMP R4, R6
JZ recovery_choice_3_3
MOVI R0, recovery_string_43
SYSCALL 1
JUMP recovery_choice_end_3
recovery_choice_3_1:
MOVI R0, recovery_string_44
SYSCALL 1
JUMP recovery_choice_end_3
recovery_choice_3_2:
MOVI R0, recovery_string_45
SYSCALL 1
JUMP recovery_choice_end_3
recovery_choice_3_3:
MOVI R0, recovery_string_46
SYSCALL 1
JUMP recovery_choice_end_3
recovery_choice_end_3:
MOVI R0, recovery_string_48
SYSCALL 1
MOVI R7, 0x5013
LDB R2, [R7]
MOVI R3, 0x0
MOVI R4, 0x0
MOVI R5, 0x0
MOVI R6, 0x10
MOVI R7, 0x4
recovery_digit_4:
CMP R3, R2
JZ recovery_digit_end_4
INC R3
INC R5
CMP R5, R6
JNZ recovery_digit_4
MOVI R5, 0
INC R4
CMP R4, R7
JNZ recovery_digit_4
MOVI R4, 0
JUMP recovery_digit_4
recovery_digit_end_4:
MOVI R6, 0x1
CMP R4, R6
JZ recovery_choice_5_1
MOVI R6, 0x2
CMP R4, R6
JZ recovery_choice_5_2
MOVI R6, 0x3
CMP R4, R6
JZ recovery_choice_5_3
MOVI R0, recovery_string_43
SYSCALL 1
JUMP recovery_choice_end_5
recovery_choice_5_1:
MOVI R0, recovery_string_44
SYSCALL 1
JUMP recovery_choice_end_5
recovery_choice_5_2:
MOVI R0, recovery_string_45
SYSCALL 1
JUMP recovery_choice_end_5
recovery_choice_5_3:
MOVI R0, recovery_string_46
SYSCALL 1
JUMP recovery_choice_end_5
recovery_choice_end_5:
MOVI R0, recovery_string_49
SYSCALL 1
MOVI R7, 0x501b
LDB R2, [R7]
MOVI R6, 0x0
CMP R2, R6
JZ recovery_choice_6_0
MOVI R6, 0x1
CMP R2, R6
JZ recovery_choice_6_1
MOVI R6, 0x2
CMP R2, R6
JZ recovery_choice_6_2
MOVI R6, 0x3
CMP R2, R6
JZ recovery_choice_6_3
MOVI R6, 0x4
CMP R2, R6
JZ recovery_choice_6_4
MOVI R6, 0x5
CMP R2, R6
JZ recovery_choice_6_5
MOVI R0, recovery_string_50
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_0:
MOVI R0, recovery_string_51
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_1:
MOVI R0, recovery_string_52
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_2:
MOVI R0, recovery_string_53
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_3:
MOVI R0, recovery_string_54
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_4:
MOVI R0, recovery_string_43
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_6_5:
MOVI R0, recovery_string_55
SYSCALL 1
JUMP recovery_choice_end_6
recovery_choice_end_6:
MOVI R0, recovery_string_56
SYSCALL 1
MOVI R7, 0x5017
LDB R2, [R7]
MOVI R6, 0x2
CMP R2, R6
JZ recovery_choice_7_2
MOVI R6, 0x3
CMP R2, R6
JZ recovery_choice_7_2
MOVI R6, 0x6
CMP R2, R6
JZ recovery_choice_7_2
MOVI R6, 0x7
CMP R2, R6
JZ recovery_choice_7_2
MOVI R0, recovery_string_21
SYSCALL 1
JUMP recovery_choice_end_7
recovery_choice_7_2:
MOVI R0, recovery_string_57
SYSCALL 1
JUMP recovery_choice_end_7
recovery_choice_end_7:
MOVI R0, recovery_string_58
SYSCALL 1
MOVI R7, 0x5017
LDB R2, [R7]
MOVI R6, 0x1
CMP R2, R6
JZ recovery_choice_8_1
MOVI R6, 0x3
CMP R2, R6
JZ recovery_choice_8_1
MOVI R6, 0x5
CMP R2, R6
JZ recovery_choice_8_1
MOVI R6, 0x7
CMP R2, R6
JZ recovery_choice_8_1
MOVI R0, recovery_string_59
SYSCALL 1
JUMP recovery_choice_end_8
recovery_choice_8_1:
MOVI R0, recovery_string_60
SYSCALL 1
JUMP recovery_choice_end_8
recovery_choice_end_8:
MOVI R0, recovery_string_61
SYSCALL 1
MOVI R7, 0x5017
LDB R2, [R7]
MOVI R6, 0x4
CMP R2, R6
JZ recovery_names_different
MOVI R6, 0x5
CMP R2, R6
JZ recovery_names_different
MOVI R6, 0x6
CMP R2, R6
JZ recovery_names_different
MOVI R6, 0x7
CMP R2, R6
JZ recovery_names_different
MOVI R7, 0x5013
LDB R2, [R7]
MOVI R6, 0x5
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x11
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x14
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x15
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x16
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x17
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x19
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x1d
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x25
CMP R2, R6
JZ recovery_names_consistent
MOVI R6, 0x35
CMP R2, R6
JZ recovery_names_consistent
MOVI R0, recovery_string_62
SYSCALL 1
JUMP recovery_record_end
recovery_names_different:
MOVI R0, recovery_string_63
SYSCALL 1
JUMP recovery_record_end
recovery_names_consistent:
MOVI R0, recovery_string_64
SYSCALL 1
recovery_record_end:
MOVI R7, 0x5003
LDB R0, [R7]
MOVI R6, 0x3
CMP R0, R6
JZ recovery_record_return
MOVI R7, 0x5017
LDB R2, [R7]
MOVI R6, 0x4
CMP R2, R6
JZ recovery_record_names_differ
MOVI R6, 0x5
CMP R2, R6
JZ recovery_record_names_differ
MOVI R6, 0x6
CMP R2, R6
JZ recovery_record_names_differ
MOVI R6, 0x7
CMP R2, R6
JZ recovery_record_names_differ
JUMP recovery_record_return
recovery_record_names_differ:
MOVI R0, recovery_string_65
SYSCALL 1
recovery_record_return:
RET
recovery_state_digit:
MOVI R4, 0x0
MOVI R5, 0x0
MOVI R6, 0x0
recovery_state_div:
CMP R4, R2
JZ recovery_state_div_end
INC R4
INC R5
CMP R5, R3
JNZ recovery_state_div
MOVI R5, 0
INC R6
JUMP recovery_state_div
recovery_state_div_end:
MOVI R4, 0x0
MOVI R2, 0x0
MOVI R3, 0x4
recovery_state_mod:
CMP R4, R6
JZ recovery_state_done
INC R4
INC R2
CMP R2, R3
JNZ recovery_state_mod
MOVI R2, 0
JUMP recovery_state_mod
recovery_state_done:
RET
recovery_cleanup_notice:
MOVI R7, 0x59a4
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_cleanup_end
MOVI R7, 0x501f
LDB R0, [R7]
MOVI R6, 0x0
CMP R0, R6
JZ recovery_cleanup_unknown
MOVI R7, 0x5017
LDB R2, [R7]
MOVI R6, 0x2
CMP R2, R6
JZ recovery_cleanup_pending
MOVI R6, 0x3
CMP R2, R6
JZ recovery_cleanup_pending
MOVI R6, 0x6
CMP R2, R6
JZ recovery_cleanup_pending
MOVI R6, 0x7
CMP R2, R6
JZ recovery_cleanup_pending
JUMP recovery_cleanup_end
recovery_cleanup_unknown:
MOVI R0, recovery_string_66
SYSCALL 1
RET
recovery_cleanup_pending:
MOVI R0, recovery_string_67
SYSCALL 1
recovery_cleanup_end:
RET
recovery_string_0: .string "Records failed.\n"
recovery_string_1: .string "Recover text failed.\n"
recovery_string_2: .string "Recover disk failed.\n"
recovery_string_3: .string "Forget failed.\n"
recovery_string_4: .string "Recovery records:\n"
recovery_string_5: .string "None.\n"
recovery_string_6: .string "Records listed.\n"
recovery_string_7: .string "Text name: "
recovery_string_8: .string "\n"
recovery_string_9: .string "Text recovered.\n"
recovery_string_10: .string "Current lines: "
recovery_string_11: .string "\nText protection: "
recovery_string_12: .string "backed-up\n"
recovery_string_13: .string "empty\n"
recovery_string_14: .string "Scope: whole disk, including other files.\nCurrent text will be kept.\nCurrent disk: "
recovery_string_15: .string "present\nCurrent disk backup: required.\n"
recovery_string_16: .string "size-invalid\n"
recovery_string_17: .string "missing\nCurrent disk backup: skipped (disk missing).\n"
recovery_string_18: .string "Disk recovered.\n"
recovery_string_19: .string "Recover disk uncertain.\n"
recovery_string_20: .string "Recovery ID: "
recovery_string_21: .string "none"
recovery_string_22: .string "\nBefore record: "
recovery_string_23: .string "unknown.\n"
recovery_string_24: .string "current disk before restore.\n"
recovery_string_25: .string "missing (disk was absent).\n"
recovery_string_26: .string "Use records to inspect.\n"
recovery_string_27: .string "Recovery records full. Review records before forgetting an ID.\n"
recovery_string_28: .string "Current text was kept. A later save updates the restored disk.\n"
recovery_string_29: .string "Delete this ID's known records and temporary disk image.\nCurrent text and disk will be kept.\n"
recovery_string_30: .string "Forget uncertain.\n"
recovery_string_31: .string "Record forgotten.\n"
recovery_string_32: .string "Deletion incomplete. Review records before retrying.\nRecovery ID: "
recovery_string_33: .string "Recovery ID: none\nBefore record: unknown.\n"
recovery_string_34: .string "Back up current text first.\n"
recovery_string_35: .string "Current text backup unavailable.\n"
recovery_string_36: .string "To confirm: "
recovery_string_37: .string " "
recovery_string_38: .string " YES\n"
recovery_string_39: .string "Confirm: "
recovery_string_40: .string " name="
recovery_string_41: .string "unknown"
recovery_string_42: .string " text="
recovery_string_43: .string "missing"
recovery_string_44: .string "valid"
recovery_string_45: .string "invalid"
recovery_string_46: .string "temporary"
recovery_string_47: .string " before="
recovery_string_48: .string " after="
recovery_string_49: .string "\ndisk="
recovery_string_50: .string "unavailable"
recovery_string_51: .string "before"
recovery_string_52: .string "after"
recovery_string_53: .string "both"
recovery_string_54: .string "different"
recovery_string_55: .string "size-invalid"
recovery_string_56: .string " cleanup="
recovery_string_57: .string "pending"
recovery_string_58: .string " partial="
recovery_string_59: .string "unreported"
recovery_string_60: .string "known"
recovery_string_61: .string " names="
recovery_string_62: .string "unknown\n"
recovery_string_63: .string "different\n"
recovery_string_64: .string "consistent\n"
recovery_string_65: .string "Record names differ.\n"
recovery_string_66: .string "Cleanup status unavailable.\n"
recovery_string_67: .string "Cleanup pending.\n"
