; D5 main-level control fragment. Enter by JUMP, never CALLI: FS has
; three nested return frames. storage_done belongs to the including main.
; Inputs: NUL-terminated command at 0x5000, valid live row invariant.
; Internal result category BE 0x5004: 0 pending, 1 success, 2 failure, 3 uncertain.
; Output-valid BE 0x501C: bit0=new ID, bit1=META state/aux available.
; BE 0x503C: body publication known successful (independent of META).
.align 4
storage_dispatch:
; Identify the verb without changing raw input or consuming scratch outputs.
 MOVI R1, save_word
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_save_input
 MOVI R1, load_word
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_load_input
 MOVI R1, classify_word_4
 CALLI storage_matches_command
 MOVI R3, 0
 CMP R0, R3
 JZ storage_backup_input
 JUMP storage_done
storage_save_input:
 CALLI prepare_management_input
 MOVI R3, 0
 CMP R0, R3
 JNZ storage_save_refused
 JUMP storage_encode
storage_backup_input:
 CALLI prepare_management_input
 MOVI R3, 0
 CMP R0, R3
 JNZ storage_backup_refused
 JUMP storage_encode
storage_load_input:
 CALLI prepare_management_input
 MOVI R3, 0
 CMP R0, R3
 JNZ storage_load_refused
 JUMP storage_load
storage_load:
MOVI R0, 0x5400
 MOVI R1, 0x5300
 MOVI R2, 512
 CALLI fs_get
MOVI R3, 0
CMP R0, R3
JNZ storage_load_failed
CALLI decode_lines
MOVI R3, 0
CMP R0, R3
JNZ storage_load_failed
CALLI commit_lines
MOVI R1, 0x5007
MOVI R0, 1
STB [R1], R0
MOVI R0, loaded_text
SYSCALL 1
JUMP storage_done
storage_load_failed:
MOVI R1, 20487
MOVI R0, 2
STB [R1], R0
MOVI R0, load_failed_text
SYSCALL 1
JUMP storage_done
storage_save_refused:
MOVI R0, save_failed_text
SYSCALL 1
JUMP storage_done
storage_backup_refused:
MOVI R0, storage_backup_failed_text
SYSCALL 1
JUMP storage_done
storage_load_refused:
MOVI R0, load_failed_text
SYSCALL 1
JUMP storage_done
storage_encode:
 CALLI encode_lines
 CALLI storage_save_length
 CALLI clear_request
MOVI R0, 1
MOVI R1, 0x5900
SYSCALL 16
CALLI storage_primary_result
MOVI R1, 22800
MOVI R2, 22948
MOVI R3, 17
CALLI copy_bytes
MOVI R1, 0x59A4
 LDB R0, [R1]
 MOVI R3, 0
 CMP R0, R3
 JZ storage_finish
MOVI R1, 20511
MOVI R0, 1
STB [R1], R0
MOVI R1, 0x500B
 LDB R0, [R1]
MOVI R3, 0
CMP R0, R3
JNZ storage_finish
CALLI storage_id_request
MOVI R1, 22794
MOVI R0, 84
STB [R1], R0
MOVI R1, 20512
MOVI R2, 22796
MOVI R3, 4
CALLI copy_bytes
MOVI R1, 20564
MOVI R2, 22817
MOVI R3, 32
CALLI copy_bytes
MOVI R0, 2
MOVI R1, 0x5900
SYSCALL 16
CALLI storage_primary_result
MOVI R3, 0
 CMP R0, R3
 JNZ storage_finish
MOVI R1, 20543
MOVI R0, 1
STB [R1], R0
MOVI R1, 0x5003
 LDB R0, [R1]
 MOVI R3, 4
 CMP R0, R3
 JNZ storage_begin_save
MOVI R1, 22948
MOVI R2, 22912
MOVI R3, 17
CALLI copy_bytes
MOVI R1, 22929
MOVI R0, 1
STB [R1], R0
JUMP storage_finish
storage_begin_save:
 CALLI storage_id_request
MOVI R0, 6
MOVI R1, 0x5900
SYSCALL 16
CALLI storage_primary_result
MOVI R3, 0
CMP R0, R3
JNZ storage_finish
CALLI storage_load_length
 MOVI R0, 0x5400
 MOVI R1, 0x5300
 CALLI fs_put
 MOVI R3, 0
 CMP R0, R3
 JNZ storage_fs_failed
 CALLI storage_id_request
MOVI R0, 7
MOVI R1, 0x5900
SYSCALL 16
CALLI storage_primary_result
 JUMP storage_finish
storage_fs_failed:
MOVI R1, 20491
MOVI R0, 1
STB [R1], R0
MOVI R1, 20495
MOVI R0, 0
STB [R1], R0
; BEGIN_SAVE success cleared old host failure. DETAIL now distinguishes a
; fresh block failure from an FS format/name/full rejection (stage zero).
CALLI clear_request
MOVI R0, 15
MOVI R1, 0x5900
SYSCALL 16
MOVI R3, 0
CMP R0, R3
JNZ storage_finish
MOVI R1, 0x5974
MOVI R2, 0x500C
MOVI R3, 4
CALLI copy_bytes
JUMP storage_finish
storage_finish:
; Primary result is immutable across supplemental META and RELEASE.
 MOVI R1, 0x500B
 LDB R0, [R1]
 MOVI R2, 1
 MOVI R3, 0
 CMP R0, R3
 JZ storage_category
 MOVI R2, 2
 MOVI R3, 8
 CMP R0, R3
 JNZ storage_category
 MOVI R2, 3
storage_category:
 MOVI R1, 0x5007
 STB [R1], R2
 MOVI R1, 0x501F
 LDB R0, [R1]
 MOVI R3, 0
 CMP R0, R3
 JZ storage_release
 CALLI storage_id_request
MOVI R0, 3
MOVI R1, 0x5900
SYSCALL 16
MOVI R3, 0
 CMP R0, R3
 JNZ storage_release
MOVI R1, 22884
MOVI R2, 20496
MOVI R3, 8
CALLI copy_bytes
MOVI R1, 20511
MOVI R0, 3
STB [R1], R0
storage_release:
 CALLI clear_request
MOVI R0, 8
MOVI R1, 0x5900
SYSCALL 16
; RELEASE is resource-only; never overwrite the saved primary result.
 MOVI R1, 0x5003
 LDB R0, [R1]
 MOVI R3, 4
 CMP R0, R3
 JZ storage_backup_notice
 MOVI R0, save_failed_text
 MOVI R1, 0x5007
 LDB R2, [R1]
 MOVI R3, 1
 CMP R2, R3
 JNZ storage_save_not_success
 MOVI R0, saved_text
 JUMP storage_notice
storage_save_not_success:
 MOVI R3, 3
 CMP R2, R3
 JNZ storage_notice
 MOVI R0, storage_save_uncertain_text
 JUMP storage_notice
storage_backup_notice:
 MOVI R0, storage_backup_failed_text
 MOVI R1, 0x5007
 LDB R2, [R1]
 MOVI R3, 1
 CMP R2, R3
 JNZ storage_backup_not_success
 MOVI R0, storage_backed_up_text
 JUMP storage_notice
storage_backup_not_success:
 MOVI R3, 3
 CMP R2, R3
 JNZ storage_notice
 MOVI R0, storage_backup_uncertain_text
storage_notice:
 SYSCALL 1
MOVI R0, storage_id_prefix
SYSCALL 1
MOVI R1, 0x501F
 LDB R2, [R1]
 MOVI R3, 0
 CMP R2, R3
 JZ storage_no_id
 MOVI R0, 0x59A4
 JUMP storage_print_id
storage_no_id:
 MOVI R0, storage_none
storage_print_id:
 SYSCALL 1
MOVI R0, storage_lf
SYSCALL 1
MOVI R0, storage_text_prefix
SYSCALL 1
CALLI storage_text_state
 SYSCALL 1
MOVI R0, storage_lf
SYSCALL 1
MOVI R1, 0x501F
 LDB R0, [R1]
 MOVI R3, 3
 CMP R0, R3
 JNZ storage_cleanup_unknown
; META aux is at most 7; bit1 is set for 2,3,6,7.
 MOVI R1, 0x5017
 LDB R0, [R1]
 MOVI R3, 2
 CMP R0, R3
 JZ storage_cleanup_pending
 INC R3
 CMP R0, R3
 JZ storage_cleanup_pending
 MOVI R3, 6
 CMP R0, R3
 JZ storage_cleanup_pending
 INC R3
 CMP R0, R3
 JZ storage_cleanup_pending
 JUMP storage_guidance
storage_cleanup_pending:
MOVI R0, storage_cleanup_pending_text
SYSCALL 1
JUMP storage_guidance
storage_cleanup_unknown:
 MOVI R1, 0x501F
 LDB R0, [R1]
 MOVI R3, 0
 CMP R0, R3
 JZ storage_guidance
MOVI R0, storage_cleanup_unknown_text
SYSCALL 1
storage_guidance:
 MOVI R1, 0x5007
 LDB R0, [R1]
 MOVI R3, 3
 CMP R0, R3
 JNZ storage_full_check
MOVI R0, storage_inspect_text
SYSCALL 1
storage_full_check:
 MOVI R1, 0x500B
 LDB R0, [R1]
 MOVI R3, 3
 CMP R0, R3
 JNZ storage_recovery_hint
MOVI R0, storage_full_text
SYSCALL 1
storage_recovery_hint:
 CALLI storage_text_state
 MOVI R3, storage_valid
 CMP R0, R3
 JNZ storage_complete
MOVI R0, storage_review_prefix
SYSCALL 1
MOVI R0, 0x59A4
 SYSCALL 1
MOVI R0, storage_review_suffix
SYSCALL 1
storage_complete:
MOVI R1, 22948
MOVI R0, 0
STB [R1], R0
JUMP storage_done
; Leaf: preserve R0, store primary result and BE failure stage.
storage_primary_result:
 MOVI R1, 0x500B
 STB [R1], R0
 MOVI R1, 0x5974
 MOVI R2, 0x500C
 MOVI R3, 0x5010
storage_primary_stage:
 LDB R4, [R1]
 STB [R2], R4
 INC R1
 INC R2
 CMP R2, R3
 JNZ storage_primary_stage
 RET
; Leaf request builder: clear ABI/fields then copy processing ID.
storage_id_request:
 MOVI R1, 0x5900
 MOVI R2, 0x5980
 MOVI R0, 0
storage_request_zero:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ storage_request_zero
 MOVI R1, 0x5903
 MOVI R0, 1
 STB [R1], R0
 MOVI R1, 0x59A4
 MOVI R2, 0x5910
 MOVI R3, 0x5921
storage_request_id:
 LDB R0, [R1]
 STB [R2], R0
 INC R1
 INC R2
 CMP R2, R3
 JNZ storage_request_id
 RET
; BE length 0..512, with no additional ISA or stack data.
storage_save_length:
 MOVI R1, 0x5023
 STB [R1], R2
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 0
 MOVI R6, 256
storage_length_next:
 CMP R3, R2
 JZ storage_length_saved
 INC R3
 INC R4
 CMP R4, R6
 JNZ storage_length_next
 MOVI R4, 0
 INC R5
 JUMP storage_length_next
storage_length_saved:
 MOVI R1, 0x5022
 STB [R1], R5
 RET
storage_load_length:
 MOVI R1, 0x5022
 LDB R3, [R1]
 INC R1
 LDB R4, [R1]
 MOVI R2, 0
 MOVI R5, 0
 MOVI R6, 256
storage_length_high:
 CMP R3, R5
 JZ storage_length_low_start
 MOVI R7, 0
storage_length_block:
 INC R2
 INC R7
 CMP R7, R6
 JNZ storage_length_block
 INC R5
 JUMP storage_length_high
storage_length_low_start:
 MOVI R5, 0
storage_length_low:
 CMP R4, R5
 JZ storage_length_loaded
 INC R2
 INC R5
 JUMP storage_length_low
storage_length_loaded:
 RET
; Return pointer to text state. Known successful PUT survives META failure.
storage_text_state:
 MOVI R1, 0x501F
 LDB R0, [R1]
 MOVI R3, 3
 CMP R0, R3
 JNZ storage_state_fallback
 MOVI R1, 0x5013
 LDB R2, [R1]
 MOVI R3, 0
 MOVI R4, 0
 MOVI R5, 4
storage_state_mod:
 CMP R3, R2
 JZ storage_state_select
 INC R3
 INC R4
 CMP R4, R5
 JNZ storage_state_mod
 MOVI R4, 0
 JUMP storage_state_mod
storage_state_select:
 MOVI R0, storage_missing
 MOVI R3, 0
 CMP R4, R3
 JZ storage_state_return
 MOVI R0, storage_valid
 INC R3
 CMP R4, R3
 JZ storage_state_return
 MOVI R0, storage_invalid
 INC R3
 CMP R4, R3
 JZ storage_state_return
 MOVI R0, storage_temporary
 RET
storage_state_fallback:
 MOVI R0, storage_unknown
 MOVI R1, 0x503F
 LDB R2, [R1]
 MOVI R3, 1
 CMP R2, R3
 JNZ storage_state_return
 MOVI R0, storage_valid
storage_state_return:
 RET
storage_save_uncertain_text: .string "Save uncertain.\n"
storage_backed_up_text: .string "Text backed up.\n"
storage_backup_failed_text: .string "Backup failed.\n"
storage_backup_uncertain_text: .string "Backup uncertain.\n"
storage_id_prefix: .string "Recovery ID: "
storage_text_prefix: .string "Text record: "
storage_none: .string "none"
storage_lf: .string "\n"
storage_missing: .string "missing"
storage_valid: .string "valid"
storage_invalid: .string "invalid"
storage_temporary: .string "temporary"
storage_unknown: .string "unknown"
storage_cleanup_pending_text: .string "Cleanup pending.\n"
storage_cleanup_unknown_text: .string "Cleanup status unavailable.\n"
storage_inspect_text: .string "Use records to inspect.\n"
storage_full_text: .string "Recovery records full. Review records before forgetting an ID.\n"
storage_review_prefix: .string "Use recover-text "
storage_review_suffix: .string " to review text recovery.\n"

.align 4
; Leaf, read-only: R1=NUL-terminated verb. R0=0 match/1 mismatch.
; All other registers/flags scratch. Raw input is never split here.
storage_matches_command:
 MOVI R2, 0x5000
 MOVI R3, 32
storage_match_leading:
 LDB R0, [R2]
 CMP R0, R3
 JNZ storage_match_next
 INC R2
 JUMP storage_match_leading
storage_match_next:
 LDB R4, [R1]
 MOVI R3, 0
 CMP R4, R3
 JZ storage_match_end
 LDB R0, [R2]
 CMP R0, R4
 JNZ storage_match_bad
 INC R1
 INC R2
 JUMP storage_match_next
storage_match_end:
 LDB R0, [R2]
 CMP R0, R3
 JZ storage_match_good
 MOVI R3, 32
 CMP R0, R3
 JNZ storage_match_bad
storage_match_good:
 MOVI R0, 0
 RET
storage_match_bad:
 MOVI R0, 1
 RET
