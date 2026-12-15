.align 4
; Zero only declared editor ranges; no reserved byte is initialized.
initialize_editor:
 MOVI R0, 0
 MOVI R1, 20480
 MOVI R2, 20675
initialize_editor_0:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ initialize_editor_0
 MOVI R1, 20736
 MOVI R2, 21280
initialize_editor_1:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ initialize_editor_1
 MOVI R1, 21504
 MOVI R2, 22529
initialize_editor_2:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ initialize_editor_2
 MOVI R1, 22784
 MOVI R2, 22965
initialize_editor_3:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ initialize_editor_3
 RET
; D5 leaf helpers. All registers/flags scratch; R0=0 success/1 rejection.
; copy_bytes: R1=source R2=destination R3=length; valid disjoint ranges.
copy_bytes:
 MOVI R0, 0
 MOVI R5, 0
copy_bytes_next:
 CMP R3, R5
 JZ helper_ok
 LDB R4, [R1]
 STB [R2], R4
 INC R1
 INC R2
 INC R5
 JUMP copy_bytes_next
helper_ok:
 MOVI R0, 0
 RET
helper_bad:
 MOVI R0, 1
 RET
; clear_request touches exactly 128 bytes and writes ABI 1 in BE order.
clear_request:
 MOVI R1, 0x5900
 MOVI R2, 0x5980
 MOVI R0, 0
clear_request_next:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ clear_request_next
 MOVI R1, 0x5903
 MOVI R0, 1
 STB [R1], R0
 JUMP helper_ok
; compare_backup: R1=current length R2=backup length, both <=512.
; Read only 0x5400 and 0x6400 within the two exact lengths.
compare_backup:
 CMP R1, R2
 JNZ helper_bad
 MOVI R3, 0
 MOVI R4, 0x5400
 MOVI R5, 0x6400
compare_backup_next:
 CMP R1, R3
 JZ helper_ok
 LDB R6, [R4]
 LDB R7, [R5]
 CMP R6, R7
 JNZ helper_bad
 INC R4
 INC R5
 INC R3
 JUMP compare_backup_next
; Clear the confirmation only, preserving the independent backup association.
clear_confirmation:
 MOVI R1, 0x5992
 MOVI R2, 0x59A4
 MOVI R0, 0
clear_confirmation_next:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ clear_confirmation_next
 RET
; arm_confirmation: R1=validated kind 1..3 R2=validated 17-byte ID.
; Caller has completed the relevant host/body/media checks (steps 7/8).
arm_confirmation:
 MOVI R3, 0x5992
 STB [R3], R1
 INC R3
 MOVI R4, 0x59A4
arm_confirmation_next:
 LDB R0, [R2]
 STB [R3], R0
 INC R2
 INC R3
 CMP R3, R4
 JNZ arm_confirmation_next
 MOVI R0, 0
 RET
; consume_confirmation: R1=kind R2=validated ID R3=YES flag.
; Every input consumes old confirmation, even when kind/ID/YES do not match.
consume_confirmation:
 MOVI R7, 1
 MOVI R4, 1
 CMP R3, R4
 JNZ consume_clear
 MOVI R4, 0x5992
 LDB R5, [R4]
 CMP R1, R5
 JNZ consume_clear
 MOVI R5, 0
 CMP R1, R5
 JZ consume_clear
 INC R4
 MOVI R6, 0x59A4
consume_compare:
 LDB R0, [R2]
 LDB R5, [R4]
 CMP R0, R5
 JNZ consume_clear
 INC R2
 INC R4
 CMP R4, R6
 JNZ consume_compare
 MOVI R7, 0
consume_clear:
 MOVI R4, 0x5992
 MOVI R5, 0x59A4
 MOVI R0, 0
consume_clear_next:
 STB [R4], R0
 INC R4
 CMP R4, R5
 JNZ consume_clear_next
 CMP R0, R7
 JZ helper_ok
 JUMP helper_bad
; backup requires a name; save/load continue to use prepare_storage_name.
prepare_required_name:
 LDB R0, [R6]
 MOVI R3, 32
 CMP R0, R3
 JNZ required_name_start
 INC R6
 JUMP prepare_required_name
required_name_start:
 MOVI R3, 0
 CMP R0, R3
 JZ helper_bad
 JUMP prepare_storage_name
; parse_recovery_arguments: R6=argument R7=kind 1..3.
; Validate the entire ID/suffix before writing work 0x5080..0x50BF.
; Output staged ID, BE kind at 0x5094, BE YES flag at 0x5098.
parse_recovery_arguments:
 MOVI R3, 32
parse_id_leading:
 LDB R0, [R6]
 CMP R0, R3
 JNZ parse_id_begin
 INC R6
 JUMP parse_id_leading
parse_id_begin:
 MOVI R2, 0x5000
parse_id_pointer:
 CMP R2, R6
 JZ parse_id_pointer_ready
 INC R2
 JUMP parse_id_pointer
parse_id_pointer_ready:
 MOVI R4, 0
parse_id_byte:
 LDB R0, [R6]
 MOVI R1, id_characters
parse_id_character:
 LDB R3, [R1]
 MOVI R5, 0
 CMP R3, R5
 JZ helper_bad
 CMP R0, R3
 JZ parse_id_accept
 INC R1
 JUMP parse_id_character
parse_id_accept:
 INC R6
 INC R4
 MOVI R5, 16
 CMP R4, R5
 JNZ parse_id_byte
 LDB R0, [R6]
 MOVI R1, 0
 CMP R0, R1
 JZ parse_id_valid
 MOVI R3, 32
 CMP R0, R3
 JNZ helper_bad
parse_id_spaces:
 INC R6
 LDB R0, [R6]
 CMP R0, R3
 JZ parse_id_spaces
 CMP R0, R1
 JZ parse_id_valid
 MOVI R3, 89
 CMP R0, R3
 JNZ helper_bad
 INC R6
 LDB R0, [R6]
 MOVI R3, 69
 CMP R0, R3
 JNZ helper_bad
 INC R6
 LDB R0, [R6]
 MOVI R3, 83
 CMP R0, R3
 JNZ helper_bad
 INC R6
 MOVI R1, 1
parse_yes_tail:
 LDB R0, [R6]
 MOVI R3, 0
 CMP R0, R3
 JZ parse_id_valid
 MOVI R3, 32
 CMP R0, R3
 JNZ helper_bad
 INC R6
 JUMP parse_yes_tail
parse_id_valid:
 MOVI R3, 0x5080
 MOVI R4, 0x50C0
 MOVI R0, 0
parse_stage_clear:
 STB [R3], R0
 INC R3
 CMP R3, R4
 JNZ parse_stage_clear
 MOVI R3, 0x5097
 STB [R3], R7
 MOVI R3, 0x509B
 STB [R3], R1
 MOVI R3, 0x5080
 MOVI R4, 0x5090
parse_stage_copy:
 LDB R0, [R2]
 STB [R3], R0
 INC R2
 INC R3
 CMP R3, R4
 JNZ parse_stage_copy
 MOVI R0, 0
 RET
; begin_operation: called only after complete validated/staged parsing.
; Consumes staged kind/YES/ID, preserves prepared name, zeros raw input/work.
begin_operation:
 MOVI R0, 0
 MOVI R1, 0x5000
 MOVI R2, 0x5080
begin_operation_clear:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ begin_operation_clear
 MOVI R1, 0x5080
 MOVI R2, 0x5040
 MOVI R3, 0x5051
begin_operation_id:
 LDB R0, [R1]
 STB [R2], R0
 INC R1
 INC R2
 CMP R2, R3
 JNZ begin_operation_id
 MOVI R0, 0
 MOVI R1, 0x5097
 LDB R0, [R1]
 MOVI R2, 0x5003
 STB [R2], R0
 MOVI R1, 0x509B
 LDB R0, [R1]
 MOVI R2, 0x503B
 STB [R2], R0
 MOVI R1, 0x5300
 MOVI R2, 0x5054
 MOVI R3, 0x5074
begin_operation_name:
 LDB R0, [R1]
 STB [R2], R0
 INC R1
 INC R2
 CMP R2, R3
 JNZ begin_operation_name
 MOVI R0, 0
 MOVI R1, 0x5080
 MOVI R2, 0x50C0
begin_operation_work:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ begin_operation_work
 RET
; print_line_count reads the 0..8 byte count, with no FS scratch.
print_line_count:
 MOVI R1, 0x50C0
 LDB R0, [R1]
 MOVI R2, 0
 MOVI R3, 48
print_line_count_ascii:
 INC R0
 INC R2
 CMP R2, R3
 JNZ print_line_count_ascii
 SYSCALL 3
 MOVI R0, 0
 RET
id_characters: .string "0123456789abcdef"

.align 4
; classify_command: split input, R7=operation 1..13, R6=argument.
; R0=0 known complete input, 1 invalid/NUL/overflow/unknown.
classify_command:
 MOVI R1, 0x50C1
 LDB R0, [R1]
 MOVI R3, 0
 CMP R0, R3
 JNZ classify_bad
 INC R1
 LDB R0, [R1]
 CMP R0, R3
 JNZ classify_bad
 CALLI split_line
 MOVI R7, 1
 MOVI R2, classify_word_1
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 2
 MOVI R2, classify_word_2
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 3
 MOVI R2, classify_word_3
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 4
 MOVI R2, classify_word_4
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 5
 MOVI R2, classify_word_5
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 6
 MOVI R2, classify_word_6
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 7
 MOVI R2, classify_word_7
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 8
 MOVI R2, classify_word_8
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 9
 MOVI R2, classify_word_9
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 10
 MOVI R2, classify_word_10
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 11
 MOVI R2, classify_word_11
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 12
 MOVI R2, classify_word_12
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
 MOVI R7, 13
 MOVI R2, classify_word_13
 CALLI compare_command
 MOVI R3, 1
 CMP R0, R3
 JZ helper_ok
classify_bad:
 MOVI R7, 0
 JUMP helper_bad
classify_word_1: .string "save"
classify_word_2: .string "load"
classify_word_3: .string "records"
classify_word_4: .string "backup"
classify_word_5: .string "recover-text"
classify_word_6: .string "recover-disk"
classify_word_7: .string "forget"
classify_word_8: .string "show"
classify_word_9: .string "insert"
classify_word_10: .string "replace"
classify_word_11: .string "delete"
classify_word_12: .string "help"
classify_word_13: .string "quit"

.align 4
; Management input preparation, with no FS/host calls.
; R0=0 parsed, 1 refused; BE operation/YES in 0x5000/0x5038 on success.
; YES is accepted only after consuming matching confirmation; query callers
; must complete host checks before explicitly calling arm_confirmation.
; Editing commands remain in the K2 dispatcher and consume confirmation there.
prepare_management_input:
 CALLI classify_command
 MOVI R3, 0
 CMP R0, R3
 JNZ management_bad
 MOVI R3, 1
 CMP R7, R3
 JZ management_save
 INC R3
 CMP R7, R3
 JZ management_load
 INC R3
 CMP R7, R3
 JZ management_records
 INC R3
 CMP R7, R3
 JZ management_backup
 INC R3
 CMP R7, R3
 JZ management_text
 INC R3
 CMP R7, R3
 JZ management_disk
 INC R3
 CMP R7, R3
 JZ management_forget
 JUMP management_bad
management_save:
 CALLI prepare_storage_name
 MOVI R7, 1
 JUMP management_named
management_load:
 CALLI prepare_storage_name
 MOVI R7, 2
 JUMP management_named
management_backup:
 CALLI prepare_required_name
 MOVI R7, 4
management_named:
 MOVI R3, 0
 CMP R0, R3
 JNZ management_bad
 JUMP management_simple
management_records:
 CALLI only_spaces
 MOVI R3, 0
 CMP R0, R3
 JNZ management_bad
 MOVI R7, 3
management_simple:
 MOVI R1, 0x5080
 MOVI R2, 0x50C0
 MOVI R0, 0
management_stage_simple:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ management_stage_simple
 MOVI R1, 0x5097
 STB [R1], R7
 CALLI clear_confirmation
 MOVI R3, 3
 CMP R7, R3
 JZ management_no_name
 JUMP begin_operation
management_text:
 MOVI R7, 1
 JUMP management_recovery
management_disk:
 MOVI R7, 2
 JUMP management_recovery
management_forget:
 MOVI R7, 3
management_recovery:
 CALLI parse_recovery_arguments
 MOVI R3, 0
 CMP R0, R3
 JNZ management_bad
 MOVI R1, 0x5097
 LDB R1, [R1]
 MOVI R2, 0x5080
 MOVI R3, 0x509B
 LDB R3, [R3]
 CALLI consume_confirmation
 MOVI R1, 0x509B
 LDB R1, [R1]
 MOVI R3, 0
 CMP R1, R3
 JZ management_recovery_ready
 CMP R0, R3
 JNZ management_bad
management_recovery_ready:
 MOVI R1, 0x5097
 LDB R0, [R1]
 INC R0
 INC R0
 INC R0
 INC R0
 STB [R1], R0
management_no_name:
 MOVI R1, 0x5300
 MOVI R2, 0x5320
 MOVI R0, 0
management_clear_name:
 STB [R1], R0
 INC R1
 CMP R1, R2
 JNZ management_clear_name
 JUMP begin_operation
management_bad:
 CALLI clear_confirmation
 JUMP helper_bad
