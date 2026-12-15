# Handmade VM Manual

このディレクトリは、VMの仕様、補助資料、テストコード解説をまとめたマニュアルです。

## 読む順番

初めて読むときは、次の順番がおすすめです。

```text
1. instruction-types.md
2. reference/instruction-fields.md
3. specs/
4. test-code-explanations/
5. HANDOFF.md
```

## ファイルの役割

| 場所 | 役割 |
|---|---|
| [instruction-types.md](instruction-types.md) | このVM専用の命令タイプと命令一覧 |
| [HANDOFF.md](HANDOFF.md) | 次回作業を再開するための短いメモ |
| [WORKLOG.md](WORKLOG.md) | 過去に実際に行った作業ログ |
| [NEXT_INSTRUCTION_GUIDELINES.md](NEXT_INSTRUCTION_GUIDELINES.md) | 今後の命令やsyscall追加方針 |
| [DOC_UPDATE_CHECKLIST.md](DOC_UPDATE_CHECKLIST.md) | 作業終わりに周辺ファイルの更新漏れを確認するチェックリスト |
| [specs/](specs/) | 命令ごとの仕様書 |
| [reference/](reference/) | fieldの読み方や、一般的な命令分類の補助資料 |
| [test-code-explanations/](test-code-explanations/) | `notes/*-test.c` や `tools/*` を読むための解説 |

## VM起動機能

実装の現在地と次の候補は[ROADMAP](../ROADMAP.md#current-status)、VMとサンプルの実行手順は[programs/README](../programs/README.md)を参照してください。

| 機能 | 概要 | 仕様 |
|---|---|---|
| 外部バイナリローダー | `program.bin` を `memory[0]` から読み込む | [specs/021-binary-loader.md](specs/021-binary-loader.md) |
| monitor mode | 引数なしで起動し、実行する `.bin` をhost側プロンプトから選ぶ | [specs/031-monitor-mode.md](specs/031-monitor-mode.md) |
| hello.bin 作成ツール | 最小バイナリを生成する | [specs/022-hello-binary-writer.md](specs/022-hello-binary-writer.md) |
| Day 53関連: 保存失敗からの復旧 | 本文復旧記録・媒体作業コピー・明示復元の設計 | [specs/053-disk-editor-recovery.md](specs/053-disk-editor-recovery.md) |
| Day 53関連: editor収容方式の比較と改訂内容 | asm正本・D先行、FS作業域の移動とコード上限20,480 byteの設計理由 | [specs/053-editor-capacity-proposal.md](specs/053-editor-capacity-proposal.md) |
| Day 53関連: 復旧hostサービス | ABI・状態・I/O契約は規約。記録・媒体部品とブロック入口・VM接続をmacOSで検証。Linux対応・検証は保留。save・backup・load接続の検証は下記の接続解説を参照 | [specs/053-recovery-host-services.md](specs/053-recovery-host-services.md) |
| Day 53関連: 復旧サービスのVM接続検証 | 同一ABIベクトル、媒体コピー、終了/親子と通常OS境界 | [test-code-explanations/053-recovery-vm.md](test-code-explanations/053-recovery-vm.md) |
| Day 53関連: editor基本部品 | 編集・codec・名前・管理入力/確認状態の実命令検証 | [test-code-explanations/053-disk-editor-parts.md](test-code-explanations/053-disk-editor-parts.md) |
| Day 53関連: save・backup・load接続 | editor・FS・hostの経路、本文/媒体/記録保持と主結果・解放の検証 | [test-code-explanations/053-disk-editor-storage.md](test-code-explanations/053-disk-editor-storage.md) |
| Day 53関連: 復旧・記録管理接続 | 本文保護・媒体復元・確認再検査・一覧/削除・新配置の両接続入り検証 | [test-code-explanations/053-disk-editor-recovery.md](test-code-explanations/053-disk-editor-recovery.md) |
| Day 53: 対話型FS editor | 連続入力・保存/復旧・再起動・全体収容/SPの検証 | [test-code-explanations/053-disk-multiline-editor.md](test-code-explanations/053-disk-multiline-editor.md) |
| Day 53関連: small-asmのincludeによるソース分割 | 構文・共通ラベル・取込み診断と学習例の検証、共有FS断片の規約・作成確認計画 | [specs/053-small-asm-include.md](specs/053-small-asm-include.md) |
| small-asm文字列・配置 | ASCII文字列・終端0・整列・MOVIの名前参照 | [specs/039-small-asm-strings.md](specs/039-small-asm-strings.md) |
| small-asmラベル対応 | 前方参照を含む分岐・CALLIの名前解決 | [specs/038-small-asm-labels.md](specs/038-small-asm-labels.md) |
| small-asm命令対応拡張 | メモリ操作とサブルーチンの5命令を追加 | [specs/037-small-asm-instructions.md](specs/037-small-asm-instructions.md) |
| small assembler | 最小アセンブリを `.bin` へ変換する | [specs/023-small-asm.md](specs/023-small-asm.md) |
| print_char_raw syscall | R0の1文字を改行なしで表示する | [specs/029-syscall-print-char-raw.md](specs/029-syscall-print-char-raw.md) |
| echo-char sample | 入力した1文字をそのまま表示する外部プログラム | [specs/025-echo-char.md](specs/025-echo-char.md) |
| prompt-echo sample | `>` を表示してから入力した1文字を表示する外部プログラム | [specs/026-prompt-echo.md](specs/026-prompt-echo.md) |
| one-char-command sample | 1文字入力を `h`, `q`, その他に分岐する外部プログラム | [specs/027-one-char-command.md](specs/027-one-char-command.md) |
| command-loop sample | `q` が入力されるまでプロンプトへ戻る外部プログラム | [specs/028-command-loop.md](specs/028-command-loop.md) |
| boot-message sample | 起動メッセージとhelp用文字列を表示する外部プログラム | [specs/029-boot-message.md](specs/029-boot-message.md) |
| line-buffer sample | Enterまでの入力をVM内メモリに保存する外部プログラム | [specs/030-line-buffer.md](specs/030-line-buffer.md) |
| word-command sample | 入力バッファを `help` / `quit` と比較する外部プログラム | [specs/032-word-command.md](specs/032-word-command.md) |
| word-command-compare sample | 文字列比較を共通サブルーチンで行う外部プログラム | [specs/034-word-command-compare.md](specs/034-word-command-compare.md) |
| word-command-loop sample | help / unknownの後に再入力する外部プログラム | [specs/035-word-command-loop.md](specs/035-word-command-loop.md) |
| echoの.asm移行 | 文字列の連続配置・0x500バッファ・54ケース照合 | [specs/040-asm-echo-command.md](specs/040-asm-echo-command.md) |
| Day 50・L1 | ブロック入出力とL共通設計 | [specs/050-block-storage.md](specs/050-block-storage.md) |
| Day 51・L2 | 媒体形式・初期化・ディレクトリ一覧 | [specs/051-disk-directory.md](specs/051-disk-directory.md) |
| Day 52・L3 | 名前付きファイルの保存・読み込み・削除 | [specs/052-fixed-slot-filesystem.md](specs/052-fixed-slot-filesystem.md) |
| Day 53・L4 | 自作FSと複数行editorの接続・配置と収容・検証計画 | [specs/053-disk-multiline-editor.md](specs/053-disk-multiline-editor.md) |
| 複数行の名前付き保存・復元 | K2のLF形式・512 byte転送12/13・全体検証後load反映 | [specs/049-multiline-storage.md](specs/049-multiline-storage.md) |
| メモリ上の複数行編集 | 固定長8行・行番号で表示/挿入/置換/削除するK1 | [specs/048-multiline-editor.md](specs/048-multiline-editor.md) |
| shellからeditorへの名前転送 | edit [name] / syscall 11・独立した子へ名前を渡し、save/loadの既定名にする | [specs/047-editor-name-transfer.md](specs/047-editor-name-transfer.md) |
| 名前付き1行保存 | named-editorのsave/load [name]・syscall 9/10・部品152/VM152/I/O157件を確認済み | [specs/046-named-line-storage.md](specs/046-named-line-storage.md) |
| shell / editorの分離 | edit / syscall 8・独立editor・明示save/load・shellへの復帰 | [specs/045-shell-editor.md](specs/045-shell-editor.md) |
| 別プログラムの起動と復帰 | run / syscall 6・固定の子を独立したVM状態で同期実行・親へ復帰 | [specs/044-program-launch.md](specs/044-program-launch.md) |
| 1行の保存・読み込み | 固定名hostファイル・syscall 4/5・0〜63 byte・失敗時の保持 | [specs/043-line-storage.md](specs/043-line-storage.md) |
| メモリ上の1行編集 | 入力と編集を分け、set / showで保持・表示・置換する | [specs/042-line-editor.md](specs/042-line-editor.md) |
| コマンド名と本文の分割 | 半角空白・空本文・echo単独の区別 | [specs/041-command-arguments.md](specs/041-command-arguments.md) |
| echo-command sample | 次の1行を表示してコマンド入力へ戻る | [specs/036-echo-command.md](specs/036-echo-command.md) |
| word-command-subroutine sample | 入力処理を `CALLI` / `RET` で呼ぶ外部プログラム | [specs/033-word-command-subroutine.md](specs/033-word-command-subroutine.md) |

Day 22 と Day 23 は開発補助ツールの追加なので、対応するCコードは `notes/` ではなく `tools/` に置きます。

Day 25 はサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `programs/echo-char.asm` と `programs/echo-char.bin` に置きます。解説は [test-code-explanations/025-echo-char.md](test-code-explanations/025-echo-char.md) にあります。

Day 26 もサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `programs/prompt-echo.asm` と `programs/prompt-echo.bin` に置きます。解説は [test-code-explanations/026-prompt-echo.md](test-code-explanations/026-prompt-echo.md) にあります。

Day 27 もサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `programs/one-char-command.asm` と `programs/one-char-command.bin` に置きます。解説は [test-code-explanations/027-one-char-command.md](test-code-explanations/027-one-char-command.md) にあります。

Day 28 もサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `programs/command-loop.asm` と `programs/command-loop.bin` に置きます。解説は [test-code-explanations/028-command-loop.md](test-code-explanations/028-command-loop.md) にあります。

Day 29 もサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `tools/write-boot-message-bin.c` と `programs/boot-message.bin` に置きます。解説は [test-code-explanations/029-boot-message.md](test-code-explanations/029-boot-message.md) にあります。

Day 30 もサンプルプログラムの追加なので、対応するコードは `notes/` ではなく `tools/write-line-buffer-bin.c` と `programs/line-buffer.bin` に置きます。解説は [test-code-explanations/030-line-buffer.md](test-code-explanations/030-line-buffer.md) にあります。

Day 31 はVM起動機能の追加なので、対応するコードは `notes/vm.c` に入ります。仕様は [specs/031-monitor-mode.md](specs/031-monitor-mode.md)、解説は [test-code-explanations/031-monitor-mode.md](test-code-explanations/031-monitor-mode.md) にあります。

Day 32 もサンプルプログラムの追加なので、対応するコードは `tools/write-word-command-bin.c` と `programs/word-command.bin` に置きます。解説は [test-code-explanations/032-word-command.md](test-code-explanations/032-word-command.md) にあります。

Day 33 もサンプルプログラムの追加です。`tools/write-word-command-subroutine-bin.c` が `programs/word-command-subroutine.bin` を生成します。解説は [test-code-explanations/033-word-command-subroutine.md](test-code-explanations/033-word-command-subroutine.md) にあります。

[Day 46のテスト解説](test-code-explanations/046-named-line-storage.md)では、名前と本文の境界、失敗時保持、入力検出と検証記録を説明します。

[Day 48のテスト解説](test-code-explanations/048-multiline-editor.md)では、行スロットの移動と入力・メモリ・スタックの検証を説明します。

[Day 49のテスト解説](test-code-explanations/049-multiline-storage.md)では、hostのbyte転送とVM上の行列変換、失敗時保持を説明します。

## 使い分け

命令の種類を探したいときは [instruction-types.md](instruction-types.md) を見ます。

作業を再開するときは [HANDOFF.md](HANDOFF.md) を見ます。

過去に何を追加したか確認したいときは [WORKLOG.md](WORKLOG.md) を見ます。

今後の命令やsyscall追加方針を確認したいときは [NEXT_INSTRUCTION_GUIDELINES.md](NEXT_INSTRUCTION_GUIDELINES.md) を見ます。

作業終わりに更新漏れを確認するときは [DOC_UPDATE_CHECKLIST.md](DOC_UPDATE_CHECKLIST.md) を見ます。

`type`, `op`, `rd`, `rs`, `imm` の意味を確認したいときは [reference/instruction-fields.md](reference/instruction-fields.md) を見ます。

ある命令の仕様を確認したいときは [specs/](specs/) を見ます。

テストコードや作成ツールが何をしているか確認したいときは [test-code-explanations/](test-code-explanations/) を見ます。

## 現在の命令

| 命令 | 概要 |
|---|---|
| `HALT` | VMを停止する |
| `RET` | スタックから戻り先PCを取り出して戻る |
| `MOV` | レジスタの値を別のレジスタへコピーする |
| `INC` | レジスタの値を1増やす |
| `DEC` | レジスタの値を1減らす |
| `ADD` | レジスタに別のレジスタの値を足す |
| `SUB` | レジスタから別のレジスタの値を引く |
| `CMP` | 2つのレジスタを比較してzero flagを更新する |
| `MOVI` | 即値をレジスタへ入れる |
| `SYSCALL` | VM外側のサービスを呼ぶ |
| `SYSCALL 0` | `R0`の下位8bitを1文字として表示し、改行も表示する |
| `SYSCALL 1` | `R0`が指す0終端文字列を表示する |
| `SYSCALL 2` | host標準入力から1 byte読み、`R0`へ入れる |
| `SYSCALL 3` | `R0`の下位8bitを1文字として改行なしで表示する |
| `SYSCALL 4` | `R0`が指す1行を固定名line.txtへ保存する |
| `SYSCALL 5` | 固定名line.txtから1行を読み、`R0`が指す領域へ格納する |
| `SYSCALL 6` | 固定のrun-child.binを子VMで同期実行し、親へ戻る |
| `SYSCALL 8` | 固定のeditor.binを子VMで同期実行し、親へ戻る |
| `SYSCALL 9` | `R0`が指す1行を`R1`が指す名前のファイルへ保存する |
| `SYSCALL 10` | `R1`が指す名前のファイルから1行を読み、`R0`が指す領域へ格納する |
| `SYSCALL 11` | `R0`が指す起動名を独立した子のargument-editor.binへ渡して同期実行する |
| `SYSCALL 12` | `R0`が指す最大512 byteを`R1`が指す名前のファイルへ保存する（`R2`はbyte数） |
| `SYSCALL 13` | `R1`が指す名前のファイルから`R0`が指す領域へ読み込む（`R2`は容量、成功時に実長を返す） |
| `JUMP` | PCを即値アドレスへ変更する |
| `CALLI` | 戻り先PCをスタックへ積んで即値アドレスへ移動する |
| `JZ` | zero flagが立っているときだけPCを即値アドレスへ変更する |
| `JNZ` | zero flagが立っていないときだけPCを即値アドレスへ変更する |
| `LDB` | メモリから1 byte読み込む |
| `STB` | メモリへ1 byte書き込む |
| `LDDI` | メモリから4 byte読み込む |
| `STDI` | メモリへ4 byte書き込む |
| `PUSH` | レジスタの32bit値をスタックへ積む |
| `POP` | スタックから32bit値をレジスタへ取り出す |

Day 34のwriterは `tools/write-word-command-compare-bin.c` です。[解説](test-code-explanations/034-word-command-compare.md)で、VM上の比較ループと戻り値を確認できます。

Day 35のwriterは `tools/write-word-command-loop-bin.c` です。[解説](test-code-explanations/035-word-command-loop.md)で、反復と上限後の読み捨て、LF / CRLFの扱いを確認できます。

Day 36のwriterは `tools/write-echo-command-bin.c` です。[解説](test-code-explanations/036-echo-command.md)で、echoへの分岐、入力バッファの再利用、本文表示を確認できます。`make test-echo-command` で54ケースを照合します。

Day 37はホスト側のsmall-asmを拡張します。[解説](test-code-explanations/037-small-asm-instructions.md)と`make test-small-asm`（Day 37時点で59ケース）で、構文から命令値への変換とVM実行を確認できます。

Day 38はsmall-asmのラベル対応です。[解説](test-code-explanations/038-small-asm-labels.md)と`make test-small-asm-labels`（44ケース）で、2回読み取りによる参照解決を確認します。既存テストはラベル関係2件を移し、57ケースです。

Day 39はsmall-asmの文字列・配置対応です。[解説](test-code-explanations/039-small-asm-strings.md)と `make test-small-asm-strings`（52ケース）で確認します。Day 38のMOVIラベル拒否テストは受理テストへ変更し、44ケースを維持しています。

Day 40はechoの.asm移行です。[解説](test-code-explanations/040-asm-echo-command.md)と `make test-asm-echo-command`で、配置とwriter版・asm版それぞれ54ケースを照合します。

Day 41はコマンド名と本文の分割です。[解説](test-code-explanations/041-command-arguments.md)と `make test-command-split test-command-arguments`で、分割14ケース・入出力74ケースを照合します。生成物は112命令・8文字列・600 byteです。

Day 42は別バッファへの1行の保持・表示・置換です。[解説](test-code-explanations/042-line-editor.md)と `make test-line-copy test-line-editor`で、部品8・入出力75ケースを照合します。147命令・10文字列・828 byteです。


Day 43は固定名line.txtへの保存・読み込みです。[解説](test-code-explanations/043-line-storage.md)と
`make test-line-storage-parts test-line-storage`で、部品38・VM経由38・入出力142ケースを照合します。
新サンプルは178命令・17文字列・1089 byteです。


Day 44はrun / syscall 6による子プログラムの同期実行と親への復帰です。[解説](test-code-explanations/044-program-launch.md)と
`make test-program-launch-parts test-program-launch`で、ロード13・VM経由17・新規入出力28と継承142ケースを照合します。
親は191命令・20文字列・1198 byte、子は3命令・12 byteです。


Day 45はshell / editorの分離です。[仕様](specs/045-shell-editor.md)と[解説](test-code-explanations/045-shell-editor.md)を参照してください。
`make run-shell`でeditから起動し、`make test-shell-editor-parts test-shell-editor`でロード14・VM経由20・入出力265ケースを確認します。
shellは827 byte、editorは965 byte。再アセンブル一致と既存サンプルの保持を確認しています。


Day 46は名前を指定する1行保存・読み込みです。[仕様](specs/046-named-line-storage.md)と[解説](test-code-explanations/046-named-line-storage.md)を参照してください。
`make run-named-editor`で起動し、`make test-named-line-storage-parts test-named-line-storage`で部品152・VM経由152・入出力157ケースを確認します。
named-editorは296命令・16文字列・1550 byteです。


Day 47はshellからeditorへの名前転送です。[仕様](specs/047-editor-name-transfer.md)と[解説](test-code-explanations/047-editor-name-transfer.md)を参照してください。
`make run-argument-shell`のedit [name]で起動名を渡し、明示save/loadの既定名として使います。
`make test-editor-name-transfer-parts test-editor-name-transfer`でロード16・名前88・VM経由37・入出力445ケースを確認します。
argument-shellは254命令・14文字列・1303 byte、argument-editorは310命令・18文字列・1648 byteです。

[Day 50のテスト解説](test-code-explanations/050-block-storage.md)では、ブロック転送の境界・故障、guestの全byte照合とスタック、再起動復元の検査を説明します。

[Day 51のテスト解説](test-code-explanations/051-disk-directory.md)では、VMによる媒体全体の検査、17回の初期化書込と故障、一覧の全検査後出力を説明します。

[Day 52のテスト解説](test-code-explanations/052-fixed-slot-filesystem.md)では、名前検索・保存・取得・削除、R2保持、故障時の転送先保持と再起動を説明します。

includeによるソース分割の処理・配置・故障検証は[Day 53関連の解説](test-code-explanations/053-small-asm-include.md)を参照してください。

新editor専用の共有FS部品の検証と省コード化は[解説](test-code-explanations/053-shared-filesystem.md)、実行は[部品検証手順](../programs/README.md#shared-fs-parts)を参照してください。

復旧hostの記録基本部品は[実装範囲](specs/053-recovery-host-services.md#record-core-stage3)、[検証の解説](test-code-explanations/053-recovery-record-core.md)、[実行手順](../programs/README.md#recovery-record-core)を参照してください。媒体部品と公開dispatchは[実装範囲](specs/053-recovery-host-services.md#media-stage4)、[検証の解説](test-code-explanations/053-recovery-media.md)、[実行手順](../programs/README.md#recovery-media-parts)を参照してください。VM接続の検証は[解説](test-code-explanations/053-recovery-vm.md)を参照してください。
