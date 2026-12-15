; 6680 buffer pointer,6684 name pointer,6688 put/get input R2 (LE words).
; 668C slot byte,6690 entry pointer (LE word),6694 actual length (LE word).
; 6698 mode byte: put=0/get=1/remove=2; 669C minimum-free byte.
; Helper bytes 66C0 minimum free,66C8 matched slot; R2 is never assigned.
; Reserved 66E0..67FF is never changed. No PUSH/POP.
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
 MOVI R4, 0x66C0
 MOVI R3, 8
 STB [R4], R3
 MOVI R4, 0x66C8
 STB [R4], R3
 MOVI R3, 0x6200
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find0_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 0
 STB [R4], R5
find0_done:
 MOVI R3, 0x6240
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find1_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 1
 STB [R4], R5
find1_done:
 MOVI R3, 0x6280
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find2_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 2
 STB [R4], R5
find2_done:
 MOVI R3, 0x62C0
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find3_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 3
 STB [R4], R5
find3_done:
 MOVI R3, 0x6300
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find4_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 4
 STB [R4], R5
find4_done:
 MOVI R3, 0x6340
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find5_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 5
 STB [R4], R5
find5_done:
 MOVI R3, 0x6380
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find6_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 6
 STB [R4], R5
find6_done:
 MOVI R3, 0x63C0
 LDB R4, [R3]
 MOVI R5, 0
 CMP R4, R5
 JNZ find7_used
 MOVI R4, 0x66C0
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
 MOVI R4, 0x66C8
 MOVI R5, 7
 STB [R4], R5
find7_done:
 MOVI R4, 0x66C8
 LDB R0, [R4]
find_return:
 MOVI R4, 0x66C0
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
 MOVI R4, 0x6698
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
 MOVI R7, 0x6680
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
 MOVI R7, 0x6688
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
 MOVI R7, 0x6684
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
 MOVI R7, 0x6686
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
 MOVI R7, 0x6685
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
 MOVI R7, 0x6684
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
 MOVI R4, 0x669C
 STB [R4], R3
 MOVI R3, 0x668C
 STB [R3], R0
 MOVI R4, 0x6698
 LDB R3, [R4]
 MOVI R4, 0
 CMP R3, R4
 JNZ fs_get_found
 MOVI R3, 8
 CMP R0, R3
 JNZ fs_slot_chosen
 MOVI R3, 0x669C
 LDB R4, [R3]
 MOVI R3, 0x668C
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
 MOVI R7, 0x668C
 LDB R3, [R7]
 MOVI R0, 0x6200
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
 MOVI R7, 0x6690
 STB [R7], R4
 INC R7
 STB [R7], R5
 INC R7
 STB [R7], R6
 INC R7
 MOVI R3, 0
 STB [R7], R3
 MOVI R7, 0x6698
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
 MOVI R1, 0x6400
 MOVI R3, 0x6600
put_zero:
 STB [R1], R0
 INC R1
 CMP R1, R3
 JNZ put_zero
 MOVI R0, 0
 MOVI R7, 0x6682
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
 MOVI R7, 0x6681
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
 MOVI R7, 0x6680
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
 MOVI R7, 0x668A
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
 MOVI R7, 0x6689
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
 MOVI R7, 0x6688
 LDB R6, [R7]
 MOVI R5, 0
put_length_low:
 CMP R5, R6
 JZ put_length_loaded
 INC R2
 INC R5
 JUMP put_length_low
put_length_loaded:
 MOVI R1, 0x6400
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
 MOVI R7, 0x668C
 LDB R1, [R7]
 INC R1
 INC R1
 MOVI R0, 0x6400
 SYSCALL 15
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R0, 0
 MOVI R7, 0x6692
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
 MOVI R7, 0x6691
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
 MOVI R7, 0x6690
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
 MOVI R7, 0x6692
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
 MOVI R7, 0x6691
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
 MOVI R7, 0x6690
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
 MOVI R7, 0x6686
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
 MOVI R7, 0x6685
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
 MOVI R7, 0x6684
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
 MOVI R7, 0x6692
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
 MOVI R7, 0x6691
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
 MOVI R7, 0x6690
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
 MOVI R7, 0x6689
 LDB R3, [R7]
 STB [R0], R3
 INC R0
 MOVI R7, 0x6688
 LDB R3, [R7]
 STB [R0], R3
 JUMP fs_directory_write
get_body:
 MOVI R0, 0
 MOVI R7, 0x6692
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
 MOVI R7, 0x6691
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
 MOVI R7, 0x6690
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
 MOVI R7, 0x6695
 STB [R7], R3
 INC R0
 LDB R3, [R0]
 MOVI R7, 0x6694
 STB [R7], R3
 MOVI R3, 0
 MOVI R7, 0x6696
 STB [R7], R3
 INC R7
 STB [R7], R3
 MOVI R0, 0
 MOVI R7, 0x6696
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
 MOVI R7, 0x6695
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
 MOVI R7, 0x6694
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
 MOVI R7, 0x668A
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
 MOVI R7, 0x6689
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
 MOVI R7, 0x6688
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
 MOVI R7, 0x668C
 LDB R1, [R7]
 INC R1
 INC R1
 MOVI R0, 0x6400
 SYSCALL 14
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R2, 0
 MOVI R7, 0x6696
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
 MOVI R7, 0x6695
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
 MOVI R7, 0x6694
 LDB R6, [R7]
 MOVI R5, 0
get_padding_length_low:
 CMP R5, R6
 JZ get_padding_length_loaded
 INC R2
 INC R5
 JUMP get_padding_length_low
get_padding_length_loaded:
 MOVI R1, 0x6400
 MOVI R3, 0
get_skip_data:
 CMP R3, R2
 JZ get_padding
 INC R1
 INC R3
 JUMP get_skip_data
get_padding:
 MOVI R3, 0x6600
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
 MOVI R7, 0x6682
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
 MOVI R7, 0x6681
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
 MOVI R7, 0x6680
 LDB R6, [R7]
 MOVI R5, 0
get_destination_low:
 CMP R5, R6
 JZ get_destination_loaded
 INC R0
 INC R5
 JUMP get_destination_low
get_destination_loaded:
 MOVI R1, 0x6400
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
 MOVI R0, 0x6200
 MOVI R1, 1
 SYSCALL 15
 MOVI R3, 0
 CMP R0, R3
 JNZ fs_failed
 MOVI R7, 0x6698
 LDB R3, [R7]
 MOVI R4, 2
 CMP R3, R4
 JZ fs_success
 MOVI R2, 0
 MOVI R7, 0x668A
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
 MOVI R7, 0x6689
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
 MOVI R7, 0x6688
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
 MOVI R7, 0x6698
 LDB R3, [R7]
 MOVI R4, 2
 CMP R3, R4
 JZ fs_early_failed
 MOVI R2, 0
 MOVI R7, 0x668A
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
 MOVI R7, 0x6689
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
 MOVI R7, 0x6688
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
