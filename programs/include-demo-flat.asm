; Unsplit reference: six instructions and a zero-terminated message.
entry:
CALLI print_message
HALT

print_message:
MOVI R1, entry
MOVI R0, message
SYSCALL 1
RET

message: .string "Include!\n"
