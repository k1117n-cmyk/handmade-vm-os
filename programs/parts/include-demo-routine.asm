; Backward reference to entry; forward reference to data in the next file.
print_message:
MOVI R1, entry
MOVI R0, message
SYSCALL 1
RET
