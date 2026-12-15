; Same layout as include-demo-flat.asm, with code and data split out.
entry:
CALLI print_message
HALT
.include "parts/include-demo-routine.asm"
.include "parts/include-demo-messages.asm"
