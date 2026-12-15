CC ?= cc
CFLAGS ?= -Wall -Wextra -pedantic

VM := handmade-vm
SMALL_ASM := tools/small-asm
BOOT_MESSAGE_WRITER := tools/write-boot-message-bin
LINE_BUFFER_WRITER := tools/write-line-buffer-bin
WORD_COMMAND_WRITER := tools/write-word-command-bin
WORD_COMMAND_SUBROUTINE_WRITER := tools/write-word-command-subroutine-bin

ASM_PROGRAMS := \
	programs/hello.asm \
	programs/echo-char.asm \
	programs/prompt-echo.asm \
	programs/one-char-command.asm \
	programs/command-loop.asm \
	programs/asm-memory-call.asm \
	programs/asm-label-call.asm \
	programs/asm-string.asm \
	programs/asm-echo-command.asm \
	programs/command-arguments.asm \
	programs/line-editor.asm \
	programs/line-storage.asm \
	programs/program-launcher.asm \
	programs/run-child.asm \
	programs/shell.asm \
	programs/editor.asm \
	programs/named-editor.asm \
	programs/argument-shell.asm \
	programs/argument-editor.asm \
	programs/multiline-editor.asm \
	programs/stored-multiline-editor.asm \
	programs/block-demo.asm \
	programs/fs-inspect.asm \
	programs/fs-console.asm \
	programs/include-demo-flat.asm \
	programs/disk-multiline-editor.asm \
	programs/include-demo.asm

BIN_PROGRAMS := $(ASM_PROGRAMS:.asm=.bin)
DATA_PROGRAMS := programs/echo-command.bin programs/word-command-loop.bin programs/word-command-compare.bin programs/boot-message.bin programs/line-buffer.bin programs/word-command.bin programs/word-command-subroutine.bin

.PHONY: run-echo-command test-echo-command run-word-command-loop test-word-command-loop run-word-command-compare test-word-command-compare all programs run-boot-message run-line-buffer run-word-command run-word-command-subroutine run-command-loop test test-monitor test-boot-message test-line-buffer test-word-command test-word-command-quit test-word-command-unknown test-word-command-subroutine clean

all: $(VM) programs tools/create-disk-image

$(VM): notes/vm.c notes/recovery-host.h notes/line-storage.h notes/program-launch.h notes/named-line-storage.h notes/named-byte-storage.h notes/block-storage.h
	$(CC) $(CFLAGS) $< -o $@

$(SMALL_ASM): tools/small-asm.c tools/small-asm-source.h
	$(CC) $(CFLAGS) $< -o $@

$(BOOT_MESSAGE_WRITER): tools/write-boot-message-bin.c
	$(CC) $(CFLAGS) $< -o $@

$(LINE_BUFFER_WRITER): tools/write-line-buffer-bin.c
	$(CC) $(CFLAGS) $< -o $@

$(WORD_COMMAND_WRITER): tools/write-word-command-bin.c
	$(CC) $(CFLAGS) $< -o $@

$(WORD_COMMAND_SUBROUTINE_WRITER): tools/write-word-command-subroutine-bin.c
	$(CC) $(CFLAGS) $< -o $@

programs: $(BIN_PROGRAMS) $(DATA_PROGRAMS)

programs/%.bin: programs/%.asm $(SMALL_ASM)
	$(SMALL_ASM) $< $@

programs/boot-message.bin: $(BOOT_MESSAGE_WRITER)
	$(BOOT_MESSAGE_WRITER) $@

programs/line-buffer.bin: $(LINE_BUFFER_WRITER)
	$(LINE_BUFFER_WRITER) $@

programs/word-command.bin: $(WORD_COMMAND_WRITER)
	$(WORD_COMMAND_WRITER) $@

programs/word-command-subroutine.bin: $(WORD_COMMAND_SUBROUTINE_WRITER)
	$(WORD_COMMAND_SUBROUTINE_WRITER) $@

run-boot-message: $(VM) programs/boot-message.bin
	./$(VM) programs/boot-message.bin

run-line-buffer: $(VM) programs/line-buffer.bin
	./$(VM) programs/line-buffer.bin

run-word-command: $(VM) programs/word-command.bin
	./$(VM) programs/word-command.bin

run-word-command-subroutine: $(VM) programs/word-command-subroutine.bin
	./$(VM) programs/word-command-subroutine.bin

run-command-loop: $(VM) programs/command-loop.bin
	./$(VM) programs/command-loop.bin

test: $(VM) programs/command-loop.bin
	printf 'h \nx\nq\n' | ./$(VM) programs/command-loop.bin

test-monitor: $(VM) programs/hello.bin programs/line-buffer.bin
	printf 'programs/hello.bin\nprograms/line-buffer.bin\nhelp\nquit\n' | ./$(VM)

test-boot-message: $(VM) programs/boot-message.bin
	printf 'h\nq\n' | ./$(VM) programs/boot-message.bin

test-line-buffer: $(VM) programs/line-buffer.bin
	printf 'help\n' | ./$(VM) programs/line-buffer.bin

test-word-command: $(VM) programs/word-command.bin
	printf 'help\n' | ./$(VM) programs/word-command.bin

test-word-command-quit: $(VM) programs/word-command.bin
	printf 'quit\n' | ./$(VM) programs/word-command.bin

test-word-command-unknown: $(VM) programs/word-command.bin
	printf 'hello\n' | ./$(VM) programs/word-command.bin

test-word-command-subroutine: $(VM) programs/word-command-subroutine.bin
	printf 'help\n' | ./$(VM) programs/word-command-subroutine.bin
	printf 'quit\n' | ./$(VM) programs/word-command-subroutine.bin
	printf 'hello\n' | ./$(VM) programs/word-command-subroutine.bin

clean:
	rm -f tools/write-echo-command-bin tools/write-word-command-loop-bin tools/write-word-command-compare-bin $(VM) $(SMALL_ASM) $(BOOT_MESSAGE_WRITER) $(LINE_BUFFER_WRITER) $(WORD_COMMAND_WRITER) $(WORD_COMMAND_SUBROUTINE_WRITER)

tools/write-word-command-compare-bin: tools/write-word-command-compare-bin.c
	$(CC) $(CFLAGS) $< -o $@

programs/word-command-compare.bin: tools/write-word-command-compare-bin
	$< $@

run-word-command-compare: $(VM) programs/word-command-compare.bin
	./$(VM) programs/word-command-compare.bin

test-word-command-compare: $(VM) programs/word-command-compare.bin
	printf 'help\n' | ./$(VM) programs/word-command-compare.bin
	printf 'quit\n' | ./$(VM) programs/word-command-compare.bin
	printf 'hello\n' | ./$(VM) programs/word-command-compare.bin

tools/write-word-command-loop-bin: tools/write-word-command-loop-bin.c
	$(CC) $(CFLAGS) $< -o $@

programs/word-command-loop.bin: tools/write-word-command-loop-bin
	$< $@

run-word-command-loop: $(VM) programs/word-command-loop.bin
	./$(VM) programs/word-command-loop.bin

test-word-command-loop: $(VM) programs/word-command-loop.bin
	python3 tools/test-word-command-loop.py ./$(VM)

tools/write-echo-command-bin: tools/write-echo-command-bin.c
	$(CC) $(CFLAGS) $< -o $@

programs/echo-command.bin: tools/write-echo-command-bin
	$< $@

run-echo-command: $(VM) programs/echo-command.bin
	./$(VM) programs/echo-command.bin

test-echo-command: $(VM) programs/echo-command.bin
	python3 tools/test-echo-command.py ./$(VM)

.PHONY: test-small-asm run-asm-memory-call

test-small-asm: $(SMALL_ASM) $(VM) programs/echo-command.bin
	python3 tools/test-small-asm.py ./$(SMALL_ASM) ./$(VM)

run-asm-memory-call: $(VM) programs/asm-memory-call.bin
	./$(VM) programs/asm-memory-call.bin

.PHONY: test-small-asm-labels run-asm-label-call

test-small-asm-labels: $(SMALL_ASM) $(VM)
	python3 tools/test-small-asm-labels.py ./$(SMALL_ASM) ./$(VM)

run-asm-label-call: $(VM) programs/asm-label-call.bin
	./$(VM) programs/asm-label-call.bin

.PHONY: test-small-asm-strings run-asm-string

test-small-asm-strings: $(SMALL_ASM) $(VM)
	python3 tools/test-small-asm-strings.py ./$(SMALL_ASM) ./$(VM)

run-asm-string: $(VM) programs/asm-string.bin
	./$(VM) programs/asm-string.bin

.PHONY: run-asm-echo-command test-asm-echo-command
run-asm-echo-command: $(VM) programs/asm-echo-command.bin
	./$(VM) programs/asm-echo-command.bin

test-asm-echo-command: $(VM) programs/asm-echo-command.bin programs/echo-command.bin
	python3 tools/test-asm-echo-command.py programs/echo-command.bin programs/asm-echo-command.bin
	python3 tools/test-echo-command.py ./$(VM) programs/echo-command.bin
	python3 tools/test-echo-command.py ./$(VM) programs/asm-echo-command.bin

.PHONY: run-command-arguments test-command-split test-command-arguments
run-command-arguments: $(VM) programs/command-arguments.bin
	./$(VM) programs/command-arguments.bin

test-command-split: $(SMALL_ASM) $(VM)
	python3 tools/test-command-split.py ./$(SMALL_ASM) ./$(VM)

test-command-arguments: $(VM) programs/command-arguments.bin
	python3 tools/test-command-arguments.py ./$(VM) programs/command-arguments.bin

.PHONY: run-line-editor test-line-copy test-line-editor
run-line-editor: $(VM) programs/line-editor.bin
	./$(VM) programs/line-editor.bin

test-line-copy: $(SMALL_ASM) $(VM)
	python3 tools/test-line-copy.py ./$(SMALL_ASM) ./$(VM)

test-line-editor: $(VM) programs/line-editor.bin
	python3 tools/test-line-editor.py ./$(VM) programs/line-editor.bin

.PHONY: run-line-storage test-line-storage-parts test-line-storage
run-line-storage: $(VM) programs/line-storage.bin
	./$(VM) programs/line-storage.bin

test-line-storage-parts:
	$(CC) $(CFLAGS) notes/043-line-storage-test.c -o /tmp/043-line-storage-test
	/tmp/043-line-storage-test
	$(CC) $(CFLAGS) -DSTORAGE_VM_TEST notes/043-line-storage-test.c -o /tmp/043-line-storage-vm-test
	/tmp/043-line-storage-vm-test

test-line-storage: $(VM) programs/line-storage.bin $(SMALL_ASM)
	python3 tools/test-line-storage.py ./$(VM) programs/line-storage.bin ./$(SMALL_ASM)

.PHONY: run-program-launcher test-program-launch-parts test-program-launch
run-program-launcher: $(VM) programs/program-launcher.bin programs/run-child.bin
	./$(VM) programs/program-launcher.bin

test-program-launch-parts:
	$(CC) $(CFLAGS) notes/044-program-launch-test.c -o /tmp/044-program-launch-test
	/tmp/044-program-launch-test
	$(CC) $(CFLAGS) -DLAUNCH_VM_TEST notes/044-program-launch-test.c -o /tmp/044-program-launch-vm-test
	/tmp/044-program-launch-vm-test

test-program-launch: $(VM) programs/program-launcher.bin programs/run-child.bin $(SMALL_ASM)
	python3 tools/test-program-launch.py ./$(VM) programs/program-launcher.bin programs/run-child.bin ./$(SMALL_ASM)

.PHONY: run-shell run-editor test-shell-editor-parts test-shell-editor
run-shell: $(VM) programs/shell.bin programs/editor.bin programs/run-child.bin
	./$(VM) programs/shell.bin

run-editor: $(VM) programs/editor.bin
	./$(VM) programs/editor.bin

test-shell-editor-parts:
	$(CC) $(CFLAGS) notes/045-shell-editor-test.c -o /tmp/045-shell-editor-test
	/tmp/045-shell-editor-test
	$(CC) $(CFLAGS) -DLAUNCH_VM_TEST notes/045-shell-editor-test.c -o /tmp/045-shell-editor-vm-test
	/tmp/045-shell-editor-vm-test

test-shell-editor: $(VM) programs/shell.bin programs/editor.bin programs/run-child.bin $(SMALL_ASM)
	python3 tools/test-shell-editor.py ./$(VM) programs/shell.bin programs/editor.bin programs/run-child.bin ./$(SMALL_ASM)

.PHONY: run-named-editor test-named-line-storage-parts test-named-line-storage
run-named-editor: $(VM) programs/named-editor.bin
	./$(VM) programs/named-editor.bin

test-named-line-storage-parts:
	$(CC) $(CFLAGS) notes/046-named-line-storage-test.c -o /tmp/046-named-line-storage-test
	/tmp/046-named-line-storage-test

test-named-line-storage: $(VM) programs/named-editor.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) -DNAMED_STORAGE_VM_TEST notes/046-named-line-storage-test.c -o /tmp/046-named-line-storage-vm-test
	/tmp/046-named-line-storage-vm-test
	python3 tools/test-named-line-storage.py ./$(VM) programs/named-editor.bin ./$(SMALL_ASM)

.PHONY: run-argument-shell run-argument-editor test-editor-name-transfer-parts test-editor-name-transfer
run-argument-shell: $(VM) programs/argument-shell.bin programs/argument-editor.bin programs/run-child.bin
	./$(VM) programs/argument-shell.bin

run-argument-editor: $(VM) programs/argument-editor.bin
	./$(VM) programs/argument-editor.bin

test-editor-name-transfer-parts:
	$(CC) $(CFLAGS) notes/047-editor-name-transfer-test.c -o /tmp/047-transfer-parts
	/tmp/047-transfer-parts

test-editor-name-transfer: $(VM) programs/argument-shell.bin programs/argument-editor.bin programs/run-child.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) -DTRANSFER_VM_TEST notes/047-editor-name-transfer-test.c -o /tmp/047-transfer-vm
	/tmp/047-transfer-vm
	python3 tools/test-editor-name-transfer.py ./$(VM) programs/argument-shell.bin programs/argument-editor.bin programs/run-child.bin ./$(SMALL_ASM)

.PHONY: run-multiline-editor test-multiline-editor-parts test-multiline-editor
run-multiline-editor: $(VM) programs/multiline-editor.bin
	./$(VM) programs/multiline-editor.bin

test-multiline-editor-parts: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/048-multiline-editor-test.c -o /tmp/048-multiline-parts
	python3 tools/test-multiline-parts.py ./$(SMALL_ASM) /tmp/048-multiline-parts

test-multiline-editor: $(VM) programs/multiline-editor.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/048-multiline-editor-test.c -o /tmp/048-multiline-parts
	python3 tools/test-multiline-editor.py ./$(VM) programs/multiline-editor.bin ./$(SMALL_ASM) /tmp/048-multiline-parts

.PHONY: test-multiline-storage-parts
test-multiline-storage-parts:
	$(CC) $(CFLAGS) notes/049-multiline-storage-test.c -o /tmp/049-byte-parts
	/tmp/049-byte-parts
	$(CC) $(CFLAGS) -DBYTE_STORAGE_VM_TEST notes/049-multiline-storage-test.c -o /tmp/049-byte-vm
	/tmp/049-byte-vm

.PHONY: run-stored-multiline-editor test-multiline-storage-codecs test-multiline-storage
run-stored-multiline-editor: $(VM) programs/stored-multiline-editor.bin
	./$(VM) programs/stored-multiline-editor.bin

test-multiline-storage-codecs: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/049-multiline-codec-test.c -o /tmp/049-codec-parts
	python3 tools/test-multiline-codecs.py ./$(SMALL_ASM) /tmp/049-codec-parts

test-multiline-storage: $(VM) programs/stored-multiline-editor.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/049-multiline-codec-test.c -o /tmp/049-codec-parts
	python3 tools/test-multiline-storage.py ./$(VM) programs/stored-multiline-editor.bin ./$(SMALL_ASM) /tmp/049-codec-parts

# Day 50: block component, VM integration, guest leaves and full I/O.
tools/create-disk-image: tools/create-disk-image.c
	$(CC) $(CFLAGS) $< -o $@

.PHONY: test-block-storage-parts test-block-demo-parts test-block-demo run-block-demo
test-block-storage-parts:
	$(CC) $(CFLAGS) notes/050-block-storage-test.c -o /tmp/050-block-host
	/tmp/050-block-host
	$(CC) $(CFLAGS) -DBLOCK_VM_TEST notes/050-block-storage-test.c -o /tmp/050-block-vm
	/tmp/050-block-vm

test-block-demo-parts: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/050-block-demo-test.c -o /tmp/050-block-demo-test
	python3 tools/test-block-parts.py ./$(SMALL_ASM) /tmp/050-block-demo-test

test-block-demo: $(VM) programs/block-demo.bin tools/create-disk-image $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/050-block-demo-test.c -o /tmp/050-block-demo-test
	python3 tools/test-block-demo.py ./$(VM) programs/block-demo.bin ./tools/create-disk-image ./$(SMALL_ASM) /tmp/050-block-demo-test

run-block-demo: $(VM) programs/block-demo.bin
	./$(VM) programs/block-demo.bin

# Day 51: extracted VM components precede console integration.
.PHONY: test-disk-directory-parts test-fs-inspect run-fs-inspect
test-disk-directory-parts: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/051-disk-directory-test.c -o /tmp/051-fs-test
	python3 tools/test-disk-directory-parts.py ./$(SMALL_ASM) /tmp/051-fs-test

test-fs-inspect: $(VM) programs/fs-inspect.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/051-disk-directory-test.c -o /tmp/051-fs-test
	python3 tools/test-fs-inspect.py ./$(VM) programs/fs-inspect.bin /tmp/051-fs-test ./$(SMALL_ASM)

run-fs-inspect: $(VM) programs/fs-inspect.bin
	./$(VM) programs/fs-inspect.bin

# Day 52: named guest FS operations and the one-line console.
.PHONY: test-fixed-slot-filesystem-parts test-fs-console run-fs-console
test-fixed-slot-filesystem-parts: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/052-fixed-slot-filesystem-test.c -o /tmp/052-fs-test
	python3 tools/test-fixed-slot-filesystem-parts.py ./$(SMALL_ASM) /tmp/052-fs-test

test-fs-console: $(VM) programs/fs-console.bin $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/052-fixed-slot-filesystem-test.c -o /tmp/052-fs-test
	python3 tools/test-fs-console.py ./$(VM) programs/fs-console.bin /tmp/052-fs-test ./$(SMALL_ASM)

run-fs-console: $(VM) programs/fs-console.bin
	./$(VM) programs/fs-console.bin

.PHONY: test-fs-console-inherited
test-fs-console-inherited: $(SMALL_ASM)
	$(CC) $(CFLAGS) notes/052-fixed-slot-filesystem-test.c -o /tmp/052-fs-test
	python3 tools/test-fs-console-inherited.py ./$(SMALL_ASM) /tmp/052-fs-test

.PHONY: test-small-asm-include
test-small-asm-include: $(SMALL_ASM)
	mkdir -p build
	$(CC) $(CFLAGS) tools/test-expand-small-asm.c -o build/test-expand-small-asm
	$(CC) $(CFLAGS) tools/test-small-asm-source-faults.c -o build/test-small-asm-source-faults
	python3 tools/test-small-asm-include.py ./$(SMALL_ASM) ./build/test-expand-small-asm ./build/test-small-asm-source-faults

programs/include-demo.bin: programs/parts/include-demo-routine.asm programs/parts/include-demo-messages.asm

.PHONY: run-include-demo test-include-demo
run-include-demo: $(VM) programs/include-demo.bin
	./$(VM) programs/include-demo.bin

test-include-demo: $(SMALL_ASM) $(VM) programs/include-demo-flat.bin programs/include-demo.bin
	python3 tools/test-include-demo.py ./$(SMALL_ASM) ./$(VM)

.PHONY: test-shared-filesystem-parts
test-shared-filesystem-parts: $(SMALL_ASM) programs/parts/fs-mount.asm programs/parts/fs-file-ops.asm programs/parts/fs-name-tables.asm
	mkdir -p build
	$(CC) $(CFLAGS) tools/test-expand-small-asm.c -o build/test-expand-small-asm
	$(CC) $(CFLAGS) notes/053-shared-filesystem-test.c -o build/shared-fs-test
	python3 tools/test-shared-filesystem-parts.py ./$(SMALL_ASM) ./build/shared-fs-test ./build/test-expand-small-asm build/shared-fs-mapping.json

build/shared-fs-probe.bin: tools/shared-fs-probe.asm programs/parts/fs-mount.asm programs/parts/fs-file-ops.asm programs/parts/fs-name-tables.asm $(SMALL_ASM)
	mkdir -p build
	$(SMALL_ASM) $< $@

.PHONY: test-shared-filesystem-layout
test-shared-filesystem-layout:
	python3 tools/test-shared-filesystem-layout.py

.PHONY: test-recovery-record-parts
test-recovery-record-parts: notes/recovery-host.h notes/053-recovery-host-test.c notes/053-recovery-record-faults.h notes/053-recovery-record-native-test.c
	mkdir -p build
	$(CC) $(CFLAGS) notes/053-recovery-host-test.c -o build/recovery-record-test
	$(CC) $(CFLAGS) notes/053-recovery-record-native-test.c -o build/recovery-record-native-test
	python3 tools/test-recovery-host.py ./build/recovery-record-test build/recovery-record-cases.json
	python3 tools/test-recovery-record-native.py ./build/recovery-record-native-test

.PHONY: test-recovery-media-parts
test-recovery-media-parts: notes/recovery-host.h notes/053-recovery-media-test.c notes/053-recovery-record-faults.h notes/053-recovery-media-native-test.c
	mkdir -p build
	$(CC) $(CFLAGS) notes/053-recovery-media-test.c -o build/recovery-media-test
	$(CC) $(CFLAGS) -DRECOVERY_NATIVE_TEST notes/053-recovery-media-test.c -o build/recovery-media-helper-native-test
	$(CC) $(CFLAGS) notes/053-recovery-media-native-test.c -o build/recovery-media-native-test
	python3 tools/test-recovery-media.py ./build/recovery-media-test build/recovery-media-cases.json
	python3 tools/test-recovery-media.py ./build/recovery-media-helper-native-test build/recovery-media-helper-native-cases.json --native
	python3 tools/test-recovery-media-native.py ./build/recovery-media-native-test build/recovery-media-native-cases.json

.PHONY: test-recovery-host-parts
test-recovery-host-parts: test-recovery-record-parts test-recovery-media-parts test-recovery-vm $(VM)
	mkdir -p build
	$(CC) $(CFLAGS) -DRECOVERY_VM_TEST notes/053-recovery-host-test.c -o build/recovery-record-vm-test
	$(CC) $(CFLAGS) -DRECOVERY_VM_TEST notes/053-recovery-media-test.c -o build/recovery-media-vm-test
	python3 tools/test-recovery-host.py ./build/recovery-record-vm-test build/recovery-record-vm-cases.json
	python3 tools/test-recovery-media.py ./build/recovery-media-vm-test build/recovery-media-vm-cases.json

.PHONY: test-recovery-vm
test-recovery-vm: $(VM) notes/053-recovery-vm-test.c notes/053-recovery-vm-entry.h
	mkdir -p build
	$(CC) $(CFLAGS) -DRECOVERY_BLOCK_HOST_TEST notes/053-recovery-vm-test.c -o build/recovery-block-host-test
	python3 tools/test-recovery-vm.py ./build/recovery-block-host-test build/recovery-block-host-cases.json --block-only
	$(CC) $(CFLAGS) notes/053-recovery-vm-test.c -o build/recovery-vm-test
	$(CC) $(CFLAGS) -DRECOVERY_NATIVE_TEST notes/053-recovery-vm-test.c -o build/recovery-vm-native-test
	python3 tools/test-recovery-vm.py ./build/recovery-vm-test build/recovery-vm-cases.json
	python3 tools/test-recovery-vm.py ./build/recovery-vm-native-test build/recovery-vm-native-cases.json --native
	python3 tools/test-recovery-cli.py ./$(VM) build/recovery-cli-cases.json

# Day 53, step 6: editor components only; FS/host operation wiring follows later.
.PHONY: test-disk-editor-parts
test-disk-editor-parts: $(SMALL_ASM) programs/parts/disk-editor-core.asm programs/parts/disk-editor-helpers.asm tools/disk-editor-probe.asm
	mkdir -p build
	$(CC) $(CFLAGS) tools/test-expand-small-asm.c -o build/test-expand-small-asm
	$(CC) $(CFLAGS) notes/053-disk-editor-test.c -o build/disk-editor-test
	python3 tools/test-disk-editor-parts.py ./$(SMALL_ASM) ./build/disk-editor-test ./build/test-expand-small-asm build/disk-editor-cases.json

build/disk-editor-probe.bin: tools/disk-editor-probe.asm programs/parts/disk-editor-core.asm programs/parts/disk-editor-helpers.asm programs/parts/fs-mount.asm programs/parts/fs-file-ops.asm programs/parts/fs-name-tables.asm $(SMALL_ASM)
	mkdir -p build
	$(SMALL_ASM) $< $@

# Stage-7 connection probe; not the interactive editor.
DISK_EDITOR_STORAGE_PARTS = programs/parts/disk-editor-storage.asm programs/parts/disk-editor-core.asm programs/parts/disk-editor-helpers.asm programs/parts/fs-mount.asm programs/parts/fs-file-ops.asm programs/parts/fs-name-tables.asm
.PHONY: test-disk-editor-storage
build/disk-editor-storage-probe.bin: tools/disk-editor-storage-probe.asm $(DISK_EDITOR_STORAGE_PARTS) $(SMALL_ASM)
	mkdir -p build
	./$(SMALL_ASM) $< $@

test-disk-editor-storage: build/disk-editor-storage-probe.bin notes/053-disk-editor-storage-test.c notes/053-recovery-record-faults.h notes/vm.c notes/recovery-host.h
	$(CC) $(CFLAGS) tools/test-expand-small-asm.c -o build/test-expand-small-asm
	$(CC) $(CFLAGS) notes/053-disk-editor-storage-test.c -o build/disk-editor-storage-test
	$(CC) $(CFLAGS) -DRECOVERY_NATIVE_TEST notes/053-disk-editor-storage-test.c -o build/disk-editor-storage-native-test
	python3 tools/test-disk-editor-storage.py ./build/disk-editor-storage-test ./build/disk-editor-storage-native-test ./build/disk-editor-storage-probe.bin build/disk-editor-storage-cases.json ./build/test-expand-small-asm

# Stage-8 recovery connection probe; interactive integration is separate.
DISK_EDITOR_RECOVERY_PARTS = programs/parts/disk-editor-recovery.asm programs/parts/disk-editor-core.asm programs/parts/disk-editor-helpers.asm programs/parts/fs-mount.asm programs/parts/fs-file-ops.asm programs/parts/fs-name-tables.asm
.PHONY: test-disk-editor-recovery
build/disk-editor-recovery-probe.bin: tools/disk-editor-recovery-probe.asm $(DISK_EDITOR_RECOVERY_PARTS) $(SMALL_ASM)
	mkdir -p build
	./$(SMALL_ASM) $< $@

test-disk-editor-recovery: build/disk-editor-recovery-probe.bin notes/053-disk-editor-recovery-test.c notes/053-recovery-record-faults.h notes/vm.c notes/recovery-host.h
	$(CC) $(CFLAGS) tools/test-expand-small-asm.c -o build/test-expand-small-asm
	$(CC) $(CFLAGS) notes/053-disk-editor-recovery-test.c -o build/disk-editor-recovery-test
	$(CC) $(CFLAGS) -DRECOVERY_NATIVE_TEST notes/053-disk-editor-recovery-test.c -o build/disk-editor-recovery-native-test
	python3 tools/test-disk-editor-recovery.py ./build/disk-editor-recovery-test ./build/disk-editor-recovery-native-test ./build/disk-editor-recovery-probe.bin build/disk-editor-recovery-cases.json ./build/test-expand-small-asm

# Relocated connection fragments together; still not the interactive editor.
DISK_EDITOR_COMBINED_PARTS = $(sort $(DISK_EDITOR_STORAGE_PARTS) $(DISK_EDITOR_RECOVERY_PARTS))
.PHONY: test-disk-editor-combined
build/disk-editor-combined-probe.bin: tools/disk-editor-combined-probe.asm $(DISK_EDITOR_COMBINED_PARTS) $(SMALL_ASM)
	mkdir -p build
	./$(SMALL_ASM) $< $@

test-disk-editor-combined: test-disk-editor-storage test-disk-editor-recovery build/disk-editor-combined-probe.bin
	DISK_EDITOR_PROBE=tools/disk-editor-combined-probe.asm python3 tools/test-disk-editor-storage.py ./build/disk-editor-storage-test ./build/disk-editor-storage-native-test ./build/disk-editor-combined-probe.bin build/disk-editor-combined-storage-cases.json ./build/test-expand-small-asm
	DISK_EDITOR_PROBE=tools/disk-editor-combined-probe.asm python3 tools/test-disk-editor-recovery.py ./build/disk-editor-recovery-test ./build/disk-editor-recovery-native-test ./build/disk-editor-combined-probe.bin build/disk-editor-combined-recovery-cases.json ./build/test-expand-small-asm

# Interactive editor: main and all seven included fragments form the product.
.PHONY: run-disk-multiline-editor test-disk-multiline-editor
programs/disk-multiline-editor.bin: programs/disk-multiline-editor.asm $(DISK_EDITOR_COMBINED_PARTS) $(SMALL_ASM)
	./$(SMALL_ASM) $< $@

run-disk-multiline-editor: $(VM) programs/disk-multiline-editor.bin
	./$(VM) programs/disk-multiline-editor.bin

test-disk-multiline-editor: $(VM) programs/disk-multiline-editor.bin build/test-expand-small-asm notes/053-disk-multiline-editor-test.c notes/053-recovery-record-faults.h notes/vm.c notes/recovery-host.h
	$(CC) $(CFLAGS) notes/053-disk-multiline-editor-test.c -o build/disk-multiline-editor-test
	$(CC) $(CFLAGS) -DRECOVERY_NATIVE_TEST notes/053-disk-multiline-editor-test.c -o build/disk-multiline-editor-native-test
	python3 tools/test-disk-multiline-editor.py ./$(VM) programs/disk-multiline-editor.bin ./$(SMALL_ASM) build/disk-multiline-editor-test build/disk-multiline-editor-native-test build/test-expand-small-asm build/disk-multiline-editor-cases.json

build/test-expand-small-asm: tools/test-expand-small-asm.c tools/small-asm-source.h
	mkdir -p build
	$(CC) $(CFLAGS) $< -o $@
