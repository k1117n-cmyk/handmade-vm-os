validate_header:
 MOVI R1, 0x6000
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
 MOVI R6, 0x6200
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
; Directory slots are checked in address order. R2 is never assigned.
; R6 is the end of the current 64-byte slot. No memory or stack scratch.
validate_directory:
 MOVI R1, 0x6200
 MOVI R6, 0x6240
svd_slot:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ svd_zeros
 MOVI R7, 1
 CMP R3, R7
 JNZ invalid_result
 INC R1
 MOVI R0, 0
svd_name:
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JZ svd_nul
 MOVI R7, 31
 CMP R0, R7
 JZ invalid_result
 MOVI R4, name_first
 MOVI R7, 0
 CMP R0, R7
 JZ svd_char
 MOVI R4, name_rest
svd_char:
 LDB R5, [R4]
 CMP R5, R7
 JZ invalid_result
 CMP R5, R3
 JZ svd_accepted
 INC R4
 JUMP svd_char
svd_accepted:
 INC R1
 INC R0
 JUMP svd_name
svd_nul:
 CMP R0, R7
 JZ invalid_result
svd_padding:
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 INC R0
 MOVI R4, 32
 CMP R0, R4
 JNZ svd_padding
 LDB R3, [R1]
 INC R1
 MOVI R7, 0
 CMP R3, R7
 JZ svd_length_ok
 MOVI R7, 1
 CMP R3, R7
 JZ svd_length_ok
 MOVI R7, 2
 CMP R3, R7
 JNZ invalid_result
 LDB R3, [R1]
 MOVI R7, 0
 CMP R3, R7
 JNZ invalid_result
svd_length_ok:
 INC R1
svd_zeros:
 MOVI R7, 0
 LDB R3, [R1]
 CMP R3, R7
 JNZ invalid_result
 INC R1
 CMP R1, R6
 JNZ svd_zeros
 MOVI R7, 0x6400
 CMP R1, R7
 JZ svd_duplicates
 MOVI R0, 0
 MOVI R7, 64
svd_next_bound:
 INC R6
 INC R0
 CMP R0, R7
 JNZ svd_next_bound
 JUMP svd_slot
; Examine all 28 pairs. R4/R5 keep the two slot addresses.
; Only used slots need pointer copies and byte comparisons.
svd_duplicates:
 MOVI R4, 0x6200
 MOVI R5, 0x6240
svd_pair:
 MOVI R7, 0
 LDB R3, [R4]
 CMP R3, R7
 JZ svd_next_outer
 LDB R3, [R5]
 CMP R3, R7
 JZ svd_next_inner
 MOVI R1, 0
svd_copy_outer:
 CMP R1, R4
 JZ svd_outer_copied
 INC R1
 JUMP svd_copy_outer
svd_outer_copied:
 MOVI R0, 0
svd_copy_inner:
 CMP R0, R5
 JZ svd_inner_copied
 INC R0
 JUMP svd_copy_inner
svd_inner_copied:
 INC R1
 INC R0
svd_compare:
 LDB R3, [R1]
 LDB R6, [R0]
 CMP R3, R6
 JNZ svd_next_inner
 CMP R3, R7
 JZ invalid_result
 INC R1
 INC R0
 JUMP svd_compare
svd_next_inner:
 MOVI R0, 0
 MOVI R1, 64
svd_inner_stride:
 INC R5
 INC R0
 CMP R0, R1
 JNZ svd_inner_stride
 MOVI R1, 0x6400
 CMP R5, R1
 JNZ svd_pair
svd_next_outer:
 MOVI R0, 0
 MOVI R1, 64
svd_outer_stride:
 INC R4
 INC R0
 CMP R0, R1
 JNZ svd_outer_stride
 MOVI R1, 0x63C0
 CMP R4, R1
 JZ svd_success
 MOVI R5, 0
svd_reset_inner:
 CMP R5, R4
 JZ svd_next_inner
 INC R5
 JUMP svd_reset_inner
svd_success:
 MOVI R0, 0
 RET
invalid_result:
 MOVI R0, 1
 RET
fs_mount:
 MOVI R0, 0x6000
 MOVI R1, 0
 SYSCALL 14
 MOVI R3, 0
 CMP R0, R3
 JNZ mount_io_failed
 CALLI validate_header
 MOVI R3, 0
 CMP R0, R3
 JNZ mount_invalid
 MOVI R0, 0x6200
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
