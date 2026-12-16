# Sample Programs

このディレクトリには、VMで読み込む小さな外部バイナリを置く。

## ビルドとVMの起動

以下のコマンドはリポジトリのルートディレクトリで実行します。VMと各サンプルの生成にはCコンパイラとmake、自動テストにはPython 3を使います。

```sh
make
```

`./handmade-vm`と、`programs/*.asm`から生成する`programs/*.bin`が用意されます。
外部バイナリを実行する場合は、引数にパスを渡します。helloの実行・再生成は[下の説明](#helloasm--hellobin)を参照してください。

```sh
./handmade-vm programs/hello.bin
```

### monitor mode

引数なしで起動すると、host側のmonitorで実行するバイナリを選べます。

```sh
./handmade-vm
```

```text
Welcome to Handmade VM
>programs/hello.bin
A
CPU halted.
>quit
Goodbye from Handmade VM
```

monitorはVM上のOSではなく、host側のCコードで外部バイナリを選ぶ入口です。
自動確認は`make test-monitor`で行います。パイプ入力では端末の入力echoがないため、monitorの`>`とプログラム出力が同じ行に続きます。

### VMの自己テスト

```sh
./handmade-vm --self-test
```

```text
A
VM flow complete.
CPU halted.
```

基本の1文字コマンドループの自動確認は`make test`です。サンプルごとの入力例・期待出力・テストは各節に示します。

## hello.asm / hello.bin

`hello.asm` と `hello.bin` は、外部バイナリローダー確認用の最小プログラム。

```asm
MOVI R0, 65
SYSCALL 0
HALT
```

byte列:

```text
40 00 00 41
60 00 00 00
01 00 00 00
```

再生成:

```sh
cc tools/write-hello-bin.c -o /tmp/write-hello-bin
/tmp/write-hello-bin
```

アセンブリ表記から再生成:

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/hello.asm programs/hello.bin
```

実行:

```sh
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm programs/hello.bin
```

期待出力:

```text
A
CPU halted.
```

## echo-char.asm / echo-char.bin

`echo-char.asm` と `echo-char.bin` は、入力系 `SYSCALL 2` の最小確認用プログラム。

```asm
SYSCALL 2
SYSCALL 0
HALT
```

byte列:

```text
60 00 00 02
60 00 00 00
01 00 00 00
```

アセンブリ表記から再生成:

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/echo-char.asm programs/echo-char.bin
```

実行:

```sh
cc notes/vm.c -o /tmp/handmade-vm
printf A | /tmp/handmade-vm programs/echo-char.bin
```

期待出力:

```text
A
CPU halted.
```

## prompt-echo.asm / prompt-echo.bin

`prompt-echo.asm` と `prompt-echo.bin` は、入力前に `>` を表示してから、入力した1文字をそのまま表示するサンプルプログラム。

```asm
MOVI R0, 62
SYSCALL 0
SYSCALL 2
SYSCALL 0
HALT
```

byte列:

```text
40 00 00 3E
60 00 00 00
60 00 00 02
60 00 00 00
01 00 00 00
```

アセンブリ表記から再生成:

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/prompt-echo.asm programs/prompt-echo.bin
```

実行:

```sh
cc notes/vm.c -o /tmp/handmade-vm
printf A | /tmp/handmade-vm programs/prompt-echo.bin
```

期待出力:

```text
>
A
CPU halted.
```

## one-char-command.asm / one-char-command.bin

`one-char-command.asm` と `one-char-command.bin` は、入力された1文字を `h`, `q`, その他に分けるサンプルプログラム。

```asm
MOVI R0, 62
SYSCALL 0
SYSCALL 2
MOVI R1, 104
CMP R0, R1
JZ 0x1C
JNZ 0x28
MOVI R0, 72
SYSCALL 0
HALT
MOVI R1, 113
CMP R0, R1
JZ 0x44
JNZ 0x38
MOVI R0, 63
SYSCALL 0
HALT
HALT
```

`h` なら `H` を表示し、`q` ならそのまま停止し、それ以外なら `?` を表示する。

アセンブリ表記から再生成:

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/one-char-command.asm programs/one-char-command.bin
```

実行:

```sh
cc notes/vm.c -o /tmp/handmade-vm
printf h | /tmp/handmade-vm programs/one-char-command.bin
printf q | /tmp/handmade-vm programs/one-char-command.bin
printf x | /tmp/handmade-vm programs/one-char-command.bin
```

期待出力:

```text
>
H
CPU halted.
```

```text
>
CPU halted.
```

```text
>
?
CPU halted.
```

## command-loop.asm / command-loop.bin

`command-loop.asm` と `command-loop.bin` は、入力された1文字を `h`, `q`, Enter, space, その他に分け、`q` 以外ではプロンプトへ戻るサンプルプログラム。

```asm
MOVI R0, 62
SYSCALL 3
SYSCALL 2
MOVI R1, 104
CMP R0, R1
JZ 0x5C
JNZ 0x1C
MOVI R1, 113
CMP R0, R1
JZ 0x74
JNZ 0x2C
MOVI R1, 10
CMP R0, R1
JZ 0x08
JNZ 0x3C
MOVI R1, 13
CMP R0, R1
JZ 0x08
JNZ 0x4C
MOVI R1, 32
CMP R0, R1
JZ 0x08
JNZ 0x68
MOVI R0, 72
SYSCALL 0
JUMP 0x00
MOVI R0, 63
SYSCALL 0
JUMP 0x00
HALT
```

`h` なら `H` を表示してプロンプトへ戻り、`q` なら停止し、Enter や space なら何も表示せず次の入力を待ち、それ以外なら `?` を表示してプロンプトへ戻る。

アセンブリ表記から再生成:

```sh
make programs/command-loop.bin
```

実行:

```sh
make
./handmade-vm programs/command-loop.bin
```

期待出力:

```text
>h
H
>x
?
>q
CPU halted.
```

自動確認する場合:

```sh
make test
```

自動確認では入力文字のechoが表示されないため、`>H`, `>?`, `>CPU halted.` のように見える。

## boot-message.bin

`boot-message.bin` は、命令列の後ろに0終端文字列を置き、起動メッセージ、help表示、終了メッセージを表示する1文字コマンドループのサンプルプログラム。

```text
0x00000000: MOVI R0, 0x100
0x00000004: SYSCALL 1
0x00000008: MOVI R0, 62
0x0000000C: SYSCALL 3
0x00000010: SYSCALL 2
...
0x00000064: MOVI R0, 0x140
0x00000068: SYSCALL 1
0x0000006C: JUMP 0x08
0x00000070: MOVI R0, 0x180
0x00000074: SYSCALL 1
0x00000078: HALT

0x00000100: "Welcome to Handmade VM\n\0"
0x00000140: "Commands:\nh: help\nq: quit\n\0"
0x00000180: "Goodbye from Handmade VM\n\0"
```

再生成:

```sh
make programs/boot-message.bin
```

実行:

```sh
make run-boot-message
```

期待出力:

```text
Welcome to Handmade VM
>h
Commands:
h: help
q: quit
>>q
Goodbye from Handmade VM
CPU halted.
```

## line-buffer.bin

`line-buffer.bin` は、Enterまでの入力をVM内メモリに保存し、0終端文字列として表示するサンプルプログラム。

```text
0x00000000: MOVI R0, 0x100
0x00000004: SYSCALL 1
0x00000008: MOVI R1, 0x180
0x0000000C: SYSCALL 2
0x00000010: MOVI R2, 10
0x00000014: CMP R0, R2
0x00000018: JZ 0x40
...
0x00000028: STB [R1], R0
0x0000002C: INC R1
0x00000030: MOVI R2, 0x1BF
0x00000034: CMP R1, R2
0x00000038: JZ 0x40
0x0000003C: JUMP 0x0C
0x00000040: MOVI R0, 0
0x00000044: STB [R1], R0
0x00000048: MOVI R0, 0x140
0x0000004C: SYSCALL 1
0x00000050: MOVI R0, 0x180
0x00000054: SYSCALL 1
0x00000058: MOVI R0, 10
0x0000005C: SYSCALL 3
0x00000060: HALT

0x00000100: "Type a word, then Enter\n>\0"
0x00000140: "You typed: \0"
0x00000180: 入力バッファ
```

再生成:

```sh
make programs/line-buffer.bin
```

実行:

```sh
make test-line-buffer
```

期待出力:

```text
Type a word, then Enter
>You typed: help
CPU halted.
```

## word-command.bin

`word-command.bin` は、Enterまでの入力をVM内メモリに保存し、入力バッファを `help` / `quit` と比較するサンプルプログラム。

```text
0x00000000: MOVI R0, 0x300
0x00000004: SYSCALL 1
0x00000008: MOVI R1, 0x500
0x0000000C: SYSCALL 2
...
0x00000044: MOVI R1, 0x500
0x00000048: LDB R0, [R1]
0x0000004C: MOVI R2, 104
0x00000050: CMP R0, R2
0x00000054: JNZ compare_quit
...

0x00000300: "Command> \0"
0x00000340: "Commands:\nhelp: show help\nquit: quit\n\0"
0x000003A0: "Goodbye from Handmade VM\n\0"
0x000003E0: "Unknown command\n\0"
0x00000500: 入力バッファ
```

再生成:

```sh
make programs/word-command.bin
```

実行:

```sh
make test-word-command
make test-word-command-quit
make test-word-command-unknown
```

期待出力:

```text
Command> Commands:
help: show help
quit: quit
CPU halted.

Command> Goodbye from Handmade VM
CPU halted.

Command> Unknown command
CPU halted.
```

## word-command-subroutine.bin

`word-command-subroutine.bin` はDay 33の入力処理を `CALLI` / `RET` で切り出した版。`CALLI` の戻り先から `help` / `quit` の比較を始める。入力は `memory[0x500]` から最大63 byteで、最後に0 byteを置く。比較と表示はDay 32と同じ。

再生成と実行:

```sh
make programs/word-command-subroutine.bin
make test-word-command-subroutine
```

先頭の命令列:

```text
0x00000000: MOVI R0, 0x300
0x00000004: SYSCALL 1
0x00000008: CALLI 0x100
0x0000000C: help比較の開始
```

## word-command-compare.bin

Day 34では `read_line` に加えて `string_equal` をCALLI/RETで呼ぶ。入力は従来どおり最大63 byte。help / quit / unknownの表示はDay 33と同じ。

```sh
make programs/word-command-compare.bin
# help / quit / hello の3分岐を順に確認
make run-word-command-compare
make test-word-command-compare
```

writerは `tools/write-word-command-compare-bin.c`。直接生成する場合:

```sh
cc tools/write-word-command-compare-bin.c -o /tmp/write-word-command-compare-bin
/tmp/write-word-command-compare-bin programs/word-command-compare.bin
```

配置は命令列 `0x000..0x0DF`、read_line `0x064`、string_equal `0x0A8`。表示文字列は従来の `0x300/0x340/0x3A0/0x3E0`、比較語は `0x420` と `0x430`、入力バッファは `0x500`。比較は0終端も含むため、`helpful` はunknownになる。

## word-command-loop.bin

Day 35はhelp / unknownの後にプロンプトへ戻り、quitで停止する版です。入力と比較はCALLI / RETで呼びます。最大63 byteを保存し、残りもLFまで消費します。CRは読み捨てるためCRLFにも対応し、CR単独では確定しません。空行はunknown、途中EOFではVMが停止します。

```sh
make programs/word-command-loop.bin
# help、hello、quit を順に入力
make run-word-command-loop
make test-word-command-loop
```

`tools/write-word-command-loop-bin.c` が生成します。直接生成する場合は次の形です。

```sh
cc tools/write-word-command-loop-bin.c -o /tmp/write-word-command-loop-bin
/tmp/write-word-command-loop-bin programs/word-command-loop.bin
```

配置はDay 34と同じです。[解説](../manual/test-code-explanations/035-word-command-loop.md)にループと入力境界の扱いをまとめています。自動テストはPython 3が必要です。

## Day 36: echoコマンド

`programs/echo-command.bin` はhelp / quitのループにechoを追加します。`echo`と完全一致すると`Text> `で次の1行を読み、表示して`Command> `へ戻ります。本文のhelpやquitは文字として表示します。`echo hello`の引数形式はまだ扱いません。

```sh
make run-echo-command
make test-echo-command
```

入力はコマンド・本文とも最大63 byte、CRを無視しLFで確定、超過分もLFまで消費します。途中EOFでは未完の行を実行・表示せず停止します。本文が空なら改行だけを表示します。

writerは `tools/write-echo-command-bin.c`、自動テストは `tools/test-echo-command.py`（Python 3、54ケース）です。[仕様](../manual/specs/036-echo-command.md)と[解説](../manual/test-code-explanations/036-echo-command.md)を参照してください。

## Day 37: アセンブリでメモリ操作とサブルーチンを書く

`asm-memory-call.asm`は14命令、56 byteのサンプルです。0x500へA、0x501へBを書き、0x28のサブルーチンを2回呼んで表示します。

```sh
make run-asm-memory-call
make test-small-asm
```

実行出力は`A`、`B`、`CPU halted.`の3行です。生成のみなら`make programs/asm-memory-call.bin`。命令間の空白やコメントは配置に影響しませんが、命令を増減すると数値の呼び出し先も変更が必要です。[解説](../manual/test-code-explanations/037-small-asm-instructions.md)を参照してください。

## Day 38: ラベルでサブルーチンを呼ぶ

`asm-label-call.asm` は数値版 `asm-memory-call.asm` の2個のCALLIを `CALLI print_byte` に置き換えたサンプルです。14命令・56 byteは数値版と同じです。

```sh
make run-asm-label-call
make test-small-asm test-small-asm-labels
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

実行出力はA / B / CPU halted.の3行です。cmpは一致なら無出力で終了します。生成のみなら `make programs/asm-label-call.bin`。ラベルは命令を消費せず、前の命令数×4の位置を表します。[解説](../manual/test-code-explanations/038-small-asm-labels.md)で前方参照と数値版との対応を確認できます。


## Day 39: 命令と文字列を同じソースへ書く

`asm-string.asm` はJUMPで文字列を飛び越し、MOVIで先頭アドレスをR0へ渡してSYSCALL 1で表示します。`.string` が終端0を加え、`.align 4` が命令の位置を揃えます。

```sh
make run-asm-string
make test-small-asm-strings
xxd programs/asm-string.bin
```

生成のみなら `make programs/asm-string.bin`。4命令と12 byteの文字列で28 byteです。出力はHello, VM! / CPU halted.の2行です。[解説](../manual/test-code-explanations/039-small-asm-strings.md)に配置の手計算があります。

## Day 40: echoを.asmへ移す

`programs/asm-echo-command.asm`から、70命令と8文字列の421 byteを生成します。文字列は命令の直後へ並べ、入力バッファは0x500を維持します。絶対配置指示の追加は不要でした。

```sh
make run-asm-echo-command
make test-asm-echo-command
```

echoの後にhello、quitを各行で入力すると、本文を表示してコマンド入力へ戻り、終了します。テストは配置照合と既存writer版・asm版それぞれ54ケースです。[仕様](../manual/specs/040-asm-echo-command.md)と[解説](../manual/test-code-explanations/040-asm-echo-command.md)を参照してください。

## Day 41: コマンド名と本文を分ける

`programs/command-arguments.asm`から600 byteのバイナリを生成します。`echo hello`は同じ行の本文を表示し、`echo`単独は従来どおりText>で次の行を読みます。先頭・区切りの半角空白を読み飛ばし、本文中と末尾の空白は保持します。`echo `は空本文です。help / quitへの空白以外の引数は拒否します。

```sh
make run-command-arguments
make test-command-split test-command-arguments
```

入力はコマンド名・空白も含め最大63 byteです。分割部品14ケース、入出力74ケースを確認します。引用符の解釈・複数引数・行編集は今後の候補です。[仕様](../manual/specs/041-command-arguments.md)と[解説](../manual/test-code-explanations/041-command-arguments.md)を参照してください。


## Day 42: メモリ上の1行を保持・表示・置換する

`programs/line-editor.asm` / `.bin`は、`set hello`で内容を置き、`show`で表示します。
入力0x500とは別の編集バッファ0x600に最大63 byteと終端0を保持し、echoやhelpの後も内容が残ります。
set単独はText>で次の1行、`set `（区切りだけ）は空内容への置換です。quitでは保存せず終了し、再起動すると空になります。
同じ行の本文は最大59 byte、次の行なら最大63 byteです。

```sh
make run-line-editor
make test-line-copy test-line-editor
```

生成物は147命令・10文字列・828 byte。部品8・入出力75ケースを照合します。
[仕様](../manual/specs/042-line-editor.md)と[解説](../manual/test-code-explanations/042-line-editor.md)を参照してください。


## Day 43: 1行をファイルへ保存・読み込みする

`programs/line-storage.asm` / `.bin`で、set / showにsave / loadを追加しました。
VMプロセスの作業ディレクトリにある固定名`line.txt`へ、本文0〜63 byteだけを保存します。
終端NUL・改行は書きません。既存ファイルは直接上書きし、保存途中の失敗では旧ファイルを保持できない場合があります。
loadはファイル全体を検証してから置換し、失敗時は編集内容を保持します。
起動時は空で、自動読み込み・自動保存は行いません。

```sh
make run-line-storage
make test-line-storage-parts test-line-storage
```

入力例は `set hello` → `save` → `quit`。再起動後に`load` → `show`でhelloを表示します。
save / loadは成功時にSaved. / Loaded.、失敗時にSave failed. / Load failed.を表示して入力へ戻ります。
178命令・17文字列・1089 byte。部品38・VM経由38・入出力142ケースを確認します。
[仕様](../manual/specs/043-line-storage.md)と[解説](../manual/test-code-explanations/043-line-storage.md)を参照してください。


## Day 44 別プログラムを起動して親へ戻る

`programs/program-launcher.asm` / `.bin` のrunコマンドは、syscall 6で固定の `programs/run-child.bin` を独立したVM状態で同期実行します。
子の終了後は親のメモリとスタックを保持し、正常終了ならRun finished.、失敗ならRun failed.を表示して入力へ戻ります。

```sh
make run-program-launcher
make test-program-launch-parts test-program-launch
```

リポジトリのルートから起動し、set keep → run → show → quitを各行で入力します。子がAを表示し、showでkeepが残ることを確認できます。
子は3命令12 byte。親は191命令・20文字列・1198 byteで、入力0x500と編集0x600の手前へ配置します。
ロード13・VM経由17・新規入出力28ケースと保存・編集の継承142ケースを確認します。
[仕様](../manual/specs/044-program-launch.md)と[解説](../manual/test-code-explanations/044-program-launch.md)を参照してください。


## Day 45 shellとeditorを分ける

`programs/shell.asm` / `.bin`の`edit`で、固定の`programs/editor.bin`を独立した子VMとして同期実行します。
shellは`Command> `でhelp / echo / run / edit / quitを受理し、editorは`Editor> `でhelp / set / show / save / load / quitを受理します。
editorのquitでshellへ戻ります。編集内容は毎回空から始まり、残すには明示的なsave、復元にはloadを使います。
保存先は起動時の作業ディレクトリの`line.txt`、本文0〜63 byte。quitとEOFでは自動保存・確認質問を行いません。

```sh
make run-shell
# edit → set hello → show → save → quit → edit → load → show → quit → quit
make test-shell-editor-parts test-shell-editor
```

editorだけを試す場合は`make run-editor`。この場合のquitはeditorを終了します。
保存はline.txtへ直接上書きし、保存途中の失敗では旧ファイルを保持する保証はありません。
loadの失敗時は編集中の内容を保持し、通知後に操作を続けられます。

新しいSYSCALL 8はeditor.bin専用です。正常HALTならshellに`Editor finished.`、起動失敗や異常停止なら`Editor failed.`を表示します。
子のEOF後にはshellも同じ標準入力のEOFで停止します。既存run / SYSCALL 6とrun-child.binは従来通りです。
shellは139命令556 byte + 14文字列271 byte = 827 byte、editorは157命令628 byte + 15文字列337 byte = 965 byte。
ロード14・VM経由20・入出力265ケース、再アセンブル一致と既存回帰セットを確認しました。
[仕様](../manual/specs/045-shell-editor.md)と[解説](../manual/test-code-explanations/045-shell-editor.md)を参照してください。


## Day 46 名前を指定する1行保存・読み込み

新しい`programs/named-editor.asm` / `.bin`を直接起動します。既存shellのeditは従来のeditorを起動します。

```sh
make run-named-editor
# set first → save a.txt → set second → save b.txt
# load a.txt → show → load b.txt → show → quit
make test-named-line-storage-parts test-named-line-storage
```

`save [name]` / `load [name]`で操作ごとに名前を指定します。省略時はline.txtで、直前の指定名は記憶しません。
名前は1〜31 byte、先頭はASCII英数字、以後は英数字・`.`・`_`・`-`。パスや引用符、名前内部の空白は使えません。
ファイルは起動時の作業ディレクトリ直下、本文は0〜63 byte。load失敗時は編集内容を保持します。
直接上書きのため、save途中失敗時に旧ファイルが残る保証はありません。起動時は空で、自動save/loadは行いません。
SYSCALL 9/10はR0に本文64 byte領域、R1に名前32 byte領域を受け、R0へ成功0/失敗1を返します。
部品152・VM経由152・入出力157ケースが通過。296命令1184 byte + 16文字列366 byte = 1550 byte、末尾の次0x60E<=0x800。
[仕様](../manual/specs/046-named-line-storage.md)と[解説](../manual/test-code-explanations/046-named-line-storage.md)を参照してください。


## Day 47 shellからeditorへ名前を渡す

2026-12-01、新しいargument-shellの`edit memo.txt`で起動名を独立した子VMへ渡せるようになりました。
子のargument-editorは空の本文から始まり、明示`load`でmemo.txtを読み、`save`で同じ名前へ保存します。
名前なしeditの既定名はline.txtです。`save other.txt` / `load other.txt`はその操作だけ別名を使い、起動時の既定名を変えません。
ファイルが無ければloadは失敗通知を出して編集を続けます。起動時の自動loadと終了時の自動saveは行いません。

```sh
make run-argument-shell
# edit memo.txt → set hello → save → quit → edit memo.txt → load → show → quit → quit
make run-argument-editor
make test-editor-name-transfer-parts test-editor-name-transfer
```

SYSCALL 11は親R0の32 byte名前領域を検証し、固定programs/argument-editor.binを起動します。
名前は046と同じ1〜31 byte、空名も受け付けます。子0xB00へコピーし、子R0=0xB00で開始します。
新入口のロード上限は0xB00 byte。既存SYSCALL 6/8と旧shell/editor/named-editorの動作は保持します。
部品はロード16・名前88、VM経由37、入出力445ケースが通過しました。
新shellは254命令1016 byte＋14文字列287 byte＝1303 byte、新editorは310命令1240 byte＋18文字列408 byte＝1648 byte。
どちらも命令・文字列末尾の次<=0x800で、再アセンブル一致を確認しています。
[仕様](../manual/specs/047-editor-name-transfer.md)と[解説](../manual/test-code-explanations/047-editor-name-transfer.md)を参照してください。


## Day 48 メモリ上の複数行編集

multiline-editorは直接起動する複数行編集サンプルです。最大8行・各63 byteで、
1始まりの行番号を使って表示・挿入・置換・削除します。本文はメモリ内だけに保持し、
quit/EOFで破棄します。保存・読み込みとshellからの起動は、このサンプルにはありません。

```sh
make run-multiline-editor
```

操作例（Multiline>に入力）:

```text
insert 1 alpha
insert 2 gamma
insert 2 beta
show
replace 2 B
insert 4
show 4
delete 1
show
quit
```

最初のshowは1: alpha、2: beta、3: gammaを各行に表示します。
最後のshowは1: B、2: gamma、3: （空行）です。
show単独は全行、show nは1行だけ。insert nはnの直前、末尾へは現在の行数+1を指定します。
replace nは1行を置換、delete nは削除して後続の番号を詰めます。
insert n / replace nの本文省略は空行です。次の入力行を本文として読む動作はありません。
本文を渡すときは番号後の最初の半角空白1個が区切りで、その後の先頭・末尾空白を保持します。

行番号は1〜9の1桁で、実際に存在する範囲へ制限します。9は挿入時も満杯なので拒否します。
不正番号・本文64 byte以上・入力全体127 byte超過・NULではEdit failed.を表示して行列を保持します。
超過してもLFまで入力を消費し、次のプロンプトで続けられます。CRは無視し、本文長はbyte単位です。
空の文書のshowはEmpty buffer.、空行1つは「1: 」を表示します。
helpでコマンド一覧を表示します。save/load/setと未知のコマンドはUnknown commandです。

再生成と検証:

```sh
make tools/small-asm
./tools/small-asm programs/multiline-editor.asm programs/multiline-editor.bin
make test-multiline-editor-parts test-multiline-editor
```

monitorでは引数なしのVMにprograms/multiline-editor.binを入力して起動できます。
終了後はmonitorへ戻り、再起動すると0行です。既存shellのeditの起動先は変えていません。
部品226・入出力282ケースを確認し、463命令1852 byte＋13文字列323 byte＝2175 byte、
末尾の次0x87F<=0x2000。再アセンブル全byte一致と別ビルドVMを確認しました。
[仕様](../manual/specs/048-multiline-editor.md)と[解説](../manual/test-code-explanations/048-multiline-editor.md)を参照してください。


## Day 49 複数行の保存と復元

stored-multiline-editorは、K1と同じ最大8行・各63 byteの編集に、名前付きsave/loadを追加した別サンプルです。
直接またはmonitorから起動し、既存shellのeditの起動先は変えません。

```sh
make run-stored-multiline-editor
```

Multiline>での操作例:

```text
insert 1 alpha
insert 2
save memo.txt
replace 1 temporary
delete 2
load memo.txt
show
quit
```

最後のshowは「1: alpha」と「2: 」を表示します。保存ファイルはalpha＋LF＋LFの7 byteです。
再起動すると0行から始まり、明示loadでだけ復元します。quit/EOFは自動保存しません。
行編集の操作は上のDay 48と同じで、save/loadだけが追加されています。

save/loadの名前省略時はlines.txt、明示名はその操作だけに使います。最後に指定した名前は記憶しません。
名前は1〜31 byte、先頭ASCII英数字、以後英数字・`.`・`_`・`-`です。
保存先は起動時の作業ディレクトリ直下です。リポジトリ直下で実行するとlines.txt等が未追跡ファイルとして現れます。
既存の.gitignoreは変更していません。line.txtは明示指定したときだけ操作します。

保存形式は各行の本文＋LFで、0行は0 byte、空行1つはLF1 byte、最大512 byteです。
非空なのに最終LFがないファイル、CRLF/NUL、9行以上、行長64 byte以上はLoad failed.で現在の本文を保持します。
旧1行サービスのファイルとは形式が違い、自動変換しません。saveは直接上書きで、途中失敗時の旧ファイル保持は保証しません。
成功はSaved./Loaded.、名前・I/O・形式の失敗はSave failed./Load failed.を表示して続行します。
入力全体127 byte超過やNULでは、K1同様コマンド識別前にEdit failed.で拒否します。LFまで消費して次へ進みます。

再生成・検証:

```sh
make tools/small-asm
./tools/small-asm programs/stored-multiline-editor.asm programs/stored-multiline-editor.bin
make test-multiline-storage-parts test-multiline-storage-codecs test-multiline-storage
```

host部品136・VM経由136・変換569・I/O377件が通過しました。
711命令2844 byte＋20文字列479 byte＝3323 byte、末尾の次0xCFB<=0x2000。
再アセンブル全byte一致、別ビルドVM、monitor再起動と通常起動入口も確認済みです。
[仕様](../manual/specs/049-multiline-storage.md)と[解説](../manual/test-code-explanations/049-multiline-storage.md)を参照してください。

## Day 50 仮想ディスクのブロック入出力

block-demoは、作業ディレクトリのdisk.imgへ512 byteを保存し、VMを起動し直して読み戻すサンプルです。
hostはブロック番号だけを受け取り、ファイル名やディレクトリの管理はまだ行いません。
C11の排他的ファイル作成（fopenのxモード）に対応するCライブラリを使います。

リポジトリ直下でビルドし、初回だけ媒体を新規作成します。

```sh
make
./tools/create-disk-image disk.img
./handmade-vm programs/block-demo.bin
```

作成成功時は `Created disk image: disk.img (8192 bytes)` と表示されます。
既にdisk.imgがある場合、作成ツールは `Create failed.` で拒否して内容を保持します。
既存の媒体を使うときは作成コマンドを省略してください。自動削除・自動初期化はしません。

起動後にwriteとquitを入力します。以下は端末で入力した文字も含む表示例です。

```text
Block> write
Written: block 15, 512 bytes.
Block> quit
Goodbye from block demo
CPU halted.
```

同じ作業ディレクトリで、もう一度起動します。

```sh
./handmade-vm programs/block-demo.bin
```

```text
Block> read
Read verified: block 15, 512 bytes.
Block> quit
Goodbye from block demo
CPU halted.
```

`Read verified` は、媒体から読んだ512 byteが00〜FFを2回並べたパターンと全て一致した通知です。
writeはblock 15だけを書き、readは書き込みません。一時ファイルの内容を手で調べる必要はありません。
同じVM内でのwrite→readでも確認できますが、起動し直すとメモリに残った内容による見かけの成功と区別できます。

help / write / read / quitは完全一致で、引数や前後の空白を付けません。
入力は127 byteまで、CRは無視しLFで確定。超過/NULではInput rejected.、未知コマンドはUnknown command.です。
媒体の欠落・サイズ不正・I/O失敗ではRead failed./Write failed.、正常に読めても内容が違う場合はRead mismatch.です。
失敗後も続行でき、quit/EOFで自動保存しません。作成途中やwrite途中の失敗で旧媒体の完全性は保証しません。

monitorでは `./handmade-vm` から `programs/block-demo.bin` を指定できます。停止後はhost側monitorへ戻ります。
直接起動のMakefile入口は `make run-block-demo` です。再生成・自動テストは次のとおりです。

```sh
./tools/small-asm programs/block-demo.asm programs/block-demo.bin
make test-block-storage-parts test-block-demo-parts test-block-demo
```

host102/VM100/作成部品6・guest部品38・I/O/作成CLI73ケース。binは150命令・14文字列・900 byteです。
自動テストの隔離用一時媒体はテスト側で管理し、読者の手動確認には使いません。
[仕様](../manual/specs/050-block-storage.md)と[解説](../manual/test-code-explanations/050-block-storage.md)を参照してください。

## Day 51 媒体の初期化と一覧

fs-inspectは、VM上でdisk.imgのheaderとdirectoryを検査し、名前と実長を一覧表示します。
名前付きデータの保存・読み込み・削除は後続段階で扱います。hostは512 byteの転送だけを行います。

リポジトリ直下でビルドします。disk.imgがない場合だけ、新規作成します。

```sh
make
./tools/create-disk-image disk.img
./handmade-vm programs/fs-inspect.bin
```

既にdisk.imgがある場合、作成コマンドは省略してください。作成ツールも既存ファイルを拒否します。
mkfs YESは媒体全体を消去します。必要なデータのある媒体では実行せず、初期化してよい媒体でだけ次を確認します。
起動時には読み書きせず、プロンプトだけを表示します。以下は端末で入力した文字も含む表示例です。

```text
FS> mkfs YES
Formatted.
FS> ls
Empty.
FS> quit
Goodbye from fs inspect
CPU halted.
```

同じ作業ディレクトリで、もう一度 `./handmade-vm programs/fs-inspect.bin` を起動します。

```text
FS> ls
Empty.
FS> quit
Goodbye from fs inspect
CPU halted.
```

help / mkfs YES / ls / quitは完全一致で、前後の空白や余分な引数を付けません。
helpは4行の操作一覧を表示します。lsは毎回headerと全directoryを検査し、全検査成功後だけ項目番号順に
`memo.txt 0 bytes` のような名前・十進実長を表示します。空ならEmpty.です。データblockは走査しません。
作成直後の全0媒体や形式不正はInvalid filesystem.、欠落・サイズ不正・読込失敗はRead failed.です。
どちらも自動初期化せず、次のコマンドを受け付けます。

mkfs YESはheader無効化→block 1〜15消去→正規headerの17回の書込です。
途中で失敗するとFormat failed.を表示して中止します。失敗後の媒体内容は保証せず、自動再試行はしません。
入力は127 byteまでで、CRを無視しLFで確定。超過/NULはLFまで消費しInput rejected.、未知/空行はUnknown command.です。
途中EOFはinput EOFで停止し、未確定行を実行しません。quit/EOFに伴う保存はありません。

monitorでは `./handmade-vm` から `programs/fs-inspect.bin` を指定します。直接起動は `make run-fs-inspect` でも行えます。
再生成とテストは次のとおりです。

```sh
./tools/small-asm programs/fs-inspect.asm programs/fs-inspect.bin
make test-disk-directory-parts test-fs-inspect
```

VM部品2,223・統合I/O77ケース。1,667命令・17文字列・7,069 byteです。
有効な複数項目fixture、不正媒体、故障、直接/monitorの再起動は自動テストが隔離媒体で照合します。
[仕様](../manual/specs/051-disk-directory.md)と[テスト解説](../manual/test-code-explanations/051-disk-directory.md)を参照してください。


## Day 52 名前付きファイルの保存・読み込み・削除

fs-consoleは、VM側で名前を検索し、disk.imgへ最大8ファイル・各512 byteを保存するサンプルです。
hostはブロック転送だけを担当します。consoleの本文は最大63 byteの1行とし、LFを1つ加えて保存します。

リポジトリ直下でビルドし、disk.imgがなければ新規作成します。

```sh
make
./tools/create-disk-image disk.img
./handmade-vm programs/fs-console.bin
```

既にdisk.imgがある場合は作成コマンドを省略します。作成ツールは既存ファイルを拒否します。
起動時に自動初期化はしません。mkfs YESは媒体全体を消去するので、初期化してよい媒体でだけ実行します。
以下は入力echoを含む端末表示の例です。

```text
FS> mkfs YES
Formatted.
FS> put memo.txt hello
Saved.
FS> ls
memo.txt 6 bytes
FS> quit
Goodbye from fs console
CPU halted.
```

同じ作業ディレクトリで `./handmade-vm programs/fs-console.bin` を再起動します。

```text
FS> get memo.txt
hello
FS> rm memo.txt
Removed.
FS> ls
Empty.
FS> quit
Goodbye from fs console
CPU halted.
```

helpは7行の操作一覧です。help / mkfs YES / ls / quitは行全体が完全一致したときだけ有効です。
put nameは空行を保存し、put nameの後の最初の半角空白だけを本文の区切りとします。
本文の先頭・末尾空白は保持します。get name / rm nameには余分な引数・末尾空白を付けません。
名前はASCII英数字から始まる1〜31 byteで、後続に英数字と`.`・`_`・`-`を使えます。
名前不正はInvalid name.、本文64 byte以上はText too long.となり、媒体へアクセスしません。
入力は127 byteまで、CRは無視しLFで確定します。超過/NULはInput rejected.、未知コマンドはUnknown command.です。
途中EOFはinput EOFで停止し、未確定行を実行しません。quit/EOFで自動保存はしません。

put/get/rmは毎回headerと全directoryを再検査します。成否通知はSaved./Save failed.、
取得失敗はLoad failed.、削除はRemoved./Remove failed.です。get成功時は本文だけを表示します。
getで表示できるのは末尾LFを持つ1〜64 byteで、それ以前にNUL/CR/LFのない形式です。
汎用FS部品が扱える任意byteでも、表示形式に合わなければ全文を出さずInvalid text.とします。
lsは051と同じ一覧形式で、読込失敗はRead failed.、形式不正はInvalid filesystem.です。
満杯でも同名上書きは可能です。rmはdirectory項目を解放し、次の新規putは最小の空き項目を再利用します。
削除は安全なデータ消去ではなく、書込失敗後の旧媒体保持や電源断耐性も保証しません。

monitorで `programs/fs-console.bin` を指定するか、`make run-fs-console` でも起動できます。
通常のbin再生成とテストは次のとおりです。

```sh
./tools/small-asm programs/fs-console.asm programs/fs-console.bin
make test-fixed-slot-filesystem-parts test-fs-console-inherited test-fs-console
```

programs/fs-console.asmが編集用の正本です。分岐・呼出先は名前付きラベルで書き、
small-asmがアドレスを解決します。ラベル定義数の上限は1,024です。
命令を挿入した後も、上記のassemblerコマンドでbinを再生成します。
検索部品は入口を1つとし、R0へ一致項目、R3へ最小空きを返し、R2を保持します。
assemblerのラベル上限と参照解決は `make test-small-asm-labels` で確認できます。

3,054命令12,216 byte＋25文字列587 byte＝12,803 byte、末尾の次は0x3203です。
[仕様](../manual/specs/052-fixed-slot-filesystem.md)と[テスト解説](../manual/test-code-explanations/052-fixed-slot-filesystem.md)に、
部品・故障・保持規約と検証の内訳を示します。

<a id="include-demo"></a>

## Day 53関連: includeでソースを分ける

`.include "parts/body.asm"`は、その指示を書いたファイルからの相対パスでソースを取り込みます。指示は小文字の独立行に書き、ラベルは前の単独行へ置きます。最上位の入力パスはコマンド実行時の作業ディレクトリ基準です。

`include-demo-flat.asm`は一つのファイルに入口・処理・文字列を書いた例です。`include-demo.asm`は処理を`parts/include-demo-routine.asm`、文字列を`parts/include-demo-messages.asm`へ分けた例です。どちらも6命令・34 byteで同じbinになります。

```sh
make programs/include-demo-flat.bin programs/include-demo.bin
cmp programs/include-demo-flat.bin programs/include-demo.bin
make run-include-demo
make test-small-asm-include test-include-demo
```

実行結果は次の2行です。

```text
Include!
CPU halted.
```

直接起動は`./handmade-vm programs/include-demo.bin`。monitorでも同じbinを指定できます。再生成は`./tools/small-asm programs/include-demo.asm programs/include-demo.bin`です。Makefileには二つの取込み先を明示依存として登録しています。

2026-12-05の検証はinclude機能93ケース（故障注入30件を含む）、学習例14ケースです。学習例は固定byte列、分割前後一致、ラベル位置の移動、二つの取込み先の変更による再生成、直接/monitor実行を確認します。[仕様](../manual/specs/053-small-asm-include.md)と[解説](../manual/test-code-explanations/053-small-asm-include.md)を参照してください。

<a id="shared-fs-parts"></a>

## Day 53関連: 新editor用の共有FS部品を検証する

programs/parts/fs-mount.asm、fs-file-ops.asm、fs-name-tables.asmは新editor専用のFS部品です。旧fs-consoleは単一asmのまま保持しています。断片には起動入口がなく、単独では実行しません。

```sh
make test-shared-filesystem-parts test-shared-filesystem-layout
make build/shared-fs-probe.bin
```

公開のmount/put/get/removeで、媒体全byte・I/O順・戻り値・R2・呼出側領域・stackを検証します。2026-12-05の検証は5,421入力を対応付けた5,445ケースと、隔離コピーでの3断片の依存変更3ケースです。対応台帳はbuild/shared-fs-mapping.jsonに生成します。旧052の検証は従来のターゲットを保持しています。2026-12-11、新editor専用FSを0x6000〜0x67FFへ移し、新ハーネスnotes/053-shared-filesystem-test.cで同じ5,445ケースを通常/独立ビルドで確認しました。独立FS試験の呼出側領域は0x7000/0x7200です。

tools/shared-fs-probe.asmとbuild/shared-fs-probe.binは配置測定・依存確認専用です。HALT 1命令を含むprobeは5,421 byteで、共有部品だけは1,322命令と文字列129 byteの5,417 byteです。新editorのbin・起動入口・host接続は含みません。[include仕様](../manual/specs/053-small-asm-include.md#fs-split-layout)と[解説](../manual/test-code-explanations/053-shared-filesystem.md)を参照してください。

<a id="recovery-record-core"></a>

## Day 53関連: host記録基本部品を検証する

```sh
make test-recovery-record-parts
```

記録基本部品の専用テストをビルドし、396プロセスケース・458回のdriver呼出しと、通常のOS境界による2ケースを実行します。ABI要求と状態表、本文記録の全byte/CRC、ID上限、公開前後の失敗、closeと資源解放を確認します。台帳はbuild/recovery-record-cases.jsonです。テストの媒体・記録は各ケースの一時ディレクトリへ隔離します。

notes/recovery-host.hの記録ルートは管理1/2/3/4/5/8/15までです。要求検査は全15操作を扱います。媒体操作を含む公開dispatchは下記の別テストで検証します。ブロック入口とSYSCALL 16の検証は[VM接続](#recovery-vm-parts)を参照してください。対話型editorの起動は[操作手順](#disk-multiline-editor)を参照してください。[host仕様の実装範囲](../manual/specs/053-recovery-host-services.md#record-core-stage3)と[検証の解説](../manual/test-code-explanations/053-recovery-record-core.md)を参照してください。

<a id="recovery-media-parts"></a>

## Day 53関連: host媒体保存・復旧部品を検証する

2026-12-06、[媒体処理の改訂規約](../manual/specs/053-recovery-host-services.md#media-open-questions)に合わせ、ID別生一時媒体の後始末・残置の照会/明示削除、DELETE_CHECKの104=0、COMMIT公開前後の失敗状態を部品検証しました。

```sh
make test-recovery-media-parts
```

2026-12-06に追加した媒体部品と公開dispatchの検証です。516プロセスケース・1,250回のdriver呼出しで、before/after記録、保存・復元、INSPECT、削除、I/O故障、確定不明と資源解放を照合します。台帳はbuild/recovery-media-cases.jsonです。

故障差替えのない通常ビルドでもhelper等の30ケース・45呼出しと、実host乱数による保存→復元の2ケースを実行します。台帳はbuild/recovery-media-helper-native-cases.jsonとbuild/recovery-media-native-cases.jsonです。すべて専用一時ディレクトリを使い、既存のdisk.imgや復旧記録を変更しません。

試験用driverがhostの編集用コピーへ既知byte列を書き込んで保存を確認します。VMのSYSCALL 16、14/15のview接続、VM上のFSとeditorはこの入口では実行しません。VM接続の検証は[別の入口](#recovery-vm-parts)で行います。Linuxでの確認は未実施です。[host仕様](../manual/specs/053-recovery-host-services.md#media-stage4)と[検証の解説](../manual/test-code-explanations/053-recovery-media.md)を参照してください。


<a id="recovery-vm-parts"></a>

## Day 53関連: 復旧サービスのVM接続を検証する

```sh
make test-recovery-host-parts
```

記録・媒体部品のhostテスト、VMのSYSCALL 16を使う同じベクトル、ブロック接続と終了/親子の追加テストを実行します。記録VMモード396ケース/458呼出し、媒体VMモード516ケース/1,250呼出しです。要求/状態だけの検査や媒体helper直呼びはVM命令実行とは区別します。媒体の更新モードはSYSCALL 15で全16 blockを編集用コピーへ書き込みます。

追加テストだけを実行する場合は次を使います。

```sh
make test-recovery-vm
```

ブロック部品98ケース、VMの状態/終了/親子188ケース、故障差替えのない通常OS境界188ケース、通常VMの直接/monitor 9ケースを実行します。PLAINの旧14/15、コピーの分離、選択中の範囲・読書き拒否とFAILED/UNCERTAIN、RELEASE後のPLAIN復帰、子の独立性、HALT/EOF/命令エラー後の解放を照合します。記録は消さず、媒体全byteと無関係なファイルを期待値へ照合します。試験は専用一時ディレクトリを使います。

台帳はbuild/recovery-record-vm-cases.json、build/recovery-media-vm-cases.json、build/recovery-block-host-cases.json、build/recovery-vm-cases.json、build/recovery-vm-native-cases.json、build/recovery-cli-cases.jsonです。macOSの通常・独立ソースビルドを確認し、Linuxの独立ビルド・実I/Oは未確認です。2026-12-10時点ではmacOSを対象とし、Linux対応・検証は保留です。新editorのbinと起動入口はまだありません。[仕様](../manual/specs/053-recovery-host-services.md#vm-stage5)と[検証の解説](../manual/test-code-explanations/053-recovery-vm.md)を参照してください。


<a id="disk-editor-parts"></a>

## disk editorの基本部品を検証する

編集・LF列変換・名前準備・管理入力解析・確認状態・要求準備を実命令で検査します。実行はリポジトリ直下から行います。

```sh
make test-disk-editor-parts
make build/disk-editor-probe.bin
```

台帳はbuild/disk-editor-cases.jsonです。編集226、codec/名前569、追加636ケースを区別し、既存ベクトルの出典と配置対応、追加ケースのSPを記録します。追加ケースは入力再利用、ID/YES、確認消費、予約領域、本文退避flagの無効化を照合します。ハーネスはFS/host用syscallを拒否します。共有FS自体は[共有FS部品検証](#shared-fs-parts)で検査します。

probeはHALTから始まる部品の配置確認用で、対話操作の入口ではありません。2026-12-10の測定は10,113 byte、2,290命令、39文字列948 byte、align 5 byte、433ラベルです。editor2断片と共有FS3断片への依存再生成と独立ビルドの全byte一致を確認しています。新editor全体のbin・復旧操作の接続と全体I/Oはこの基本部品検証には含みません。save/backup/loadの経路は[接続検証](#disk-editor-storage)を参照してください。[仕様](../manual/specs/053-disk-multiline-editor.md#editor-parts-stage6)と[解説](../manual/test-code-explanations/053-disk-editor-parts.md)を参照してください。


<a id="disk-editor-storage"></a>

## disk editorのsave・backup・load接続を検証する

リポジトリ直下から次を実行します。テストごとに作成する一時ディレクトリだけを使用します。

```sh
make test-disk-editor-storage
make build/disk-editor-storage-probe.bin
```

接続断片はprograms/parts/disk-editor-storage.asm、入口はtools/disk-editor-storage-probe.asmです。テストが初期本文とコマンドを与え、本番のVM/FS/host経路で1操作を実行します。probeを単独で対話操作する入口ではありません。

台帳はbuild/disk-editor-storage-cases.jsonです。2026-12-11、通常ビルドと隔離したソースからの独立ビルドで各169ケース（試験境界160、通常OS境界9）が通過しました。本文/媒体/全記録のbyte列、固定通知、予約領域、CALLI/RET、資源解放を照合します。通常OS境界版は故障差替えなしでhostの実乱数IDを使います。

probeは12,229 byte（2,737命令、58文字列1,273 byte、align 8 byte、505ラベル）、最小SP=0xFFFF4です。通常/独立再アセンブルの全byte一致を確認します。6断片の依存をMakefileに含みます。新editor全体・復旧/管理経路・直接/monitorの対話操作はこの接続検証には含みません。[接続の解説](../manual/test-code-explanations/053-disk-editor-storage.md)と[仕様D5](../manual/specs/053-disk-multiline-editor.md#d5-recovery-flow)を参照してください。


<a id="disk-editor-recovery"></a>

## disk editorの復旧・記録管理の接続検証

```sh
make test-disk-editor-recovery
make build/disk-editor-recovery-probe.bin
```

接続断片はprograms/parts/disk-editor-recovery.asm、入口はtools/disk-editor-recovery-probe.asmです。テストが初期本文・確認状態・1コマンドを与え、records/recover-text/recover-disk/forgetを本番VM/FS/hostへ接続します。probeを対話操作する入口ではありません。

台帳はbuild/disk-editor-recovery-cases.jsonです。2026-12-11、通常/独立ソースビルドで各248ケース（試験境界239、通常OS境界9）が通過した。接続probeは16,305 byte、3,509命令、107文字列2,264 byte、整列5 byte、649ラベル、末尾の次0x3fb1、最小SP=0xFFFF4。

固定通知、本文・全媒体・全記録、確認/退避対応、予約領域、CALLI/RETと資源解放を照合します。通常OS境界版の新IDは実host乱数です。独立ビルド/再アセンブルの全byte一致、6断片の依存再生成を確認しました。新配置と保存接続を同居させた1操作probeは[両接続入り検証](#disk-editor-combined)を参照してください。対話操作・再起動復旧と全体収容は[全体検証](#disk-multiline-editor)を参照してください。[解説](../manual/test-code-explanations/053-disk-editor-recovery.md)と[仕様の部分実績](../manual/specs/053-disk-multiline-editor.md#editor-recovery-stage8)を参照してください。


<a id="disk-editor-combined"></a>

## Day 53関連: 新配置で保存・復旧の両接続を検証する

```sh
make test-disk-editor-combined
make build/disk-editor-combined-probe.bin
```

tools/disk-editor-combined-probe.asmは保存・復旧・基本2・共有FS3の7断片を各1回取り込みます。テストが用意した完全な1コマンドを入力を変更しないmatcherで振り分け、1操作後にHALTします。対話型editorの起動入口ではありません。

2026-12-11、FS作業域だけを0x6000〜0x67FFへ移し、本文保護の転送/比較先を0x6400へ対応させました。editor作業域と表示文は保持します。通常/独立ソースビルドで単独の保存169・復旧248ケースに加え、両接続入りbinでも同じ169＋248ケースを確認しました。台帳はbuild/disk-editor-combined-storage-cases.jsonとbuild/disk-editor-combined-recovery-cases.jsonです。各ケースは専用プロセス/一時場所を使い、既存媒体へ触れません。

両接続入りprobeは18,481 byte（3,971命令15,884 byte＋126文字列2,589 byte＋整列8 byte）、721ラベル、末尾の次0x4831、新上限20,480 byteまで1,999 byteです。入口は入力を変更しないmatcherによる振分けと終了先の18命令で、旧測定のHALT 2命令より64 byte増えています。最小SP=0xFFFF4、RETのPC/SP復帰、旧FS域を含む全コード/定数・新FS予約域保持、本文/媒体/記録・固定通知・資源解放を確認しました。再組立/独立ビルドの全byte一致と7断片の依存再生成も照合しています。

これは新配置の部品と1操作接続の結果です。対話用mainと全体SP・再起動の検証は[全体検証](#disk-multiline-editor)を参照してください。[仕様の実測](../manual/specs/053-disk-multiline-editor.md#editor-relocation-2026-12-11)を参照してください。

<a id="disk-multiline-editor"></a>

## 自作FSで複数行を保存・復元する

```sh
make all
vm_project="$PWD"
vm_demo="$(mktemp -d)"
cd "$vm_demo"
"$vm_project/tools/create-disk-image" disk.img
"$vm_project/handmade-vm" "$vm_project/programs/fs-console.bin"
# mkfs YES → quit
"$vm_project/handmade-vm" "$vm_project/programs/disk-multiline-editor.bin"
# insert 1 alpha → insert 2 → save memo.txt → quit
"$vm_project/handmade-vm" "$vm_project/programs/disk-multiline-editor.bin"
# show は Empty buffer.。load memo.txt → show で2行を復元
```

作業ディレクトリのdisk.imgと.vm-recovery/を使います。空の作業場所では、
create-disk-imageでdisk.imgを作ってから、fs-consoleでmkfs YESを実行します。
初期化は媒体の内容を消すため、上の例は専用の空の作業場所を使ってください。
editor自身は自動初期化しません。
起動時は0行で、自動load/saveは行いません。既定名はlines.txt、明示名は操作ごとです。
リポジトリ直下からのmake run-disk-multiline-editorも利用でき、その作業場所の媒体を使います。
最大8行・各63 byte、空行と末尾空行もLF形式で保存します。名前はhostファイル名へのfallbackに使いません。
helpで編集と復旧操作の一覧を表示します。

通常saveは本文復旧記録と媒体置換を伴い、結果・Recovery ID・Text recordを表示します。
Save uncertain.は確定不明です。recordsで状態を調べ、recover-text IDで本文復元の確認画面を出し、
直後のrecover-text ID YESで実行します。空でない本文は先にbackup nameで退避します。
recover-disk IDは媒体全体を復元し、他ファイルにも影響します。現在本文は保持します。
forget IDも確認後のYESが必要です。確認とYESの間に別の入力を挟むと確認を解除します。
quitとEOFは自動保存しません。IDはrecordsから選びます。

monitorでは./handmade-vmを引数なしで起動し、programs/disk-multiline-editor.binを指定します。
quitでmonitorへ戻り、再起動後も明示loadが必要です。

```sh
make programs/disk-multiline-editor.bin
./tools/small-asm programs/disk-multiline-editor.asm /tmp/disk-multiline-editor.bin
cmp programs/disk-multiline-editor.bin /tmp/disk-multiline-editor.bin
make test-disk-multiline-editor
```

正本は入口asmと7断片です。Makeは全8ファイルの変更でbinを再生成します。
検証は専用の一時ディレクトリで行い、作業場所の媒体・復旧記録を変更しません。
台帳はbuild/disk-multiline-editor-cases.json。通常/独立ビルドで364論理ケース
（旧編集280＋全体84）を確認し、全体binは19,181 byte、最小SP=0xFFFF4です。
通常OS境界と製品VM、故障注入版を区別します。[仕様の全体実績](../manual/specs/053-disk-multiline-editor.md#editor-interactive-stage9)と
[検証の解説](../manual/test-code-explanations/053-disk-multiline-editor.md)を参照してください。
