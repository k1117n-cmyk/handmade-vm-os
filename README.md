# Handmade VM OS

自作CPU、自作VM、自作OS、自作シェル、自作エディターへ進むためのシリーズ用リポジトリです。

完成コードを急いで作るのではなく、1つの命令を小さく分解し、仕様カード、手計算、`fetch`、`decode`、`execute`、Cコードへの置き換えを順番に確認します。

公開記事:

- [【低レイヤ入門】C言語で仮想マシン自作：アセンブリからVM実装への「目線の切り替え」を学ぶ](https://pc-fan.net/handmade-vm-builder-eye/)

## まず読むもの

最初は次の順番で読むと、目的と練習方法が追いやすいです。

1. [ROADMAP.md](ROADMAP.md)
2. [HANDWRITING_GUIDE.md](HANDWRITING_GUIDE.md)
3. [vm-builder-eye-practice.md](vm-builder-eye-practice.md)
4. [manual/README.md](manual/README.md)
5. [manual/instruction-types.md](manual/instruction-types.md)
6. [manual/reference/instruction-fields.md](manual/reference/instruction-fields.md)
7. [WORKBOOK_001_HALT.md](WORKBOOK_001_HALT.md)

`HALT` をかなりやさしく分解した説明は [HALT_FOR_BEGINNERS.md](HALT_FOR_BEGINNERS.md) にあります。

## このリポジトリで扱うこと

- 1MB の byte-addressed memory を持つ小さなVM
- 32bit big-endian instruction fetch
- `R0`-`R7`, `PC`, `SP`, `zero_flag` を使う最小CPU状態
- `HALT`, `RET`, `MOV`, `INC`, `DEC`, `ADD`, `SUB`, `CMP`, `MOVI`, `SYSCALL`, `JUMP`, `CALLI`, `JZ`, `JNZ`, `LDB`, `STB`, `LDDI`, `STDI`, `PUSH`, `POP` などの命令を1つずつ実装する練習
- アセンブリ表記、命令field、Cコードの対応づけ

最終的には次の形を目指します。

```text
host macOS（Linux対応は保留、2026-12-10時点）
  -> 自作VM本体 C
  -> 自作CPU ISA
  -> 自作OS
  -> 自作shell
  -> 自作editor
```

## ディレクトリ構成

| 場所 | 内容 |
|---|---|
| [manual/](manual/README.md) | 仕様・命令一覧・テストコードの解説 |
| [notes/](notes/) | 命令・部品のCテストと統合VMの`vm.c` |
| [programs/](programs/README.md) | VM上で動かすサンプルと、実行・再生成・テストの手順 |
| [tools/](tools/) | assembler、バイナリ作成ツール、自動テスト |

ソースをincludeで分ける学習例は[実行手順](programs/README.md#include-demo)、disk editorは[基本部品の検証手順](programs/README.md#disk-editor-parts)と[save・backup・loadの接続検証手順](programs/README.md#disk-editor-storage)、[復旧・記録管理の接続検証手順](programs/README.md#disk-editor-recovery)、[新配置の両接続入り検証手順](programs/README.md#disk-editor-combined)を参照してください。

## 現在地と次の候補

実装済みの範囲と今後の工程は、[ROADMAPの現在地](ROADMAP.md#current-status)にまとめています。
作業再開時の確認は[HANDOFF](manual/HANDOFF.md)、過去の作業履歴は[WORKLOG](manual/WORKLOG.md)を参照してください。

## 試し方

リポジトリのルートディレクトリでビルドします。

```sh
make
```

VMの起動・monitor・自己テストは[programs/READMEの共通手順](programs/README.md#ビルドとvmの起動)、サンプルごとの操作例・期待出力は以下の案内を参照してください。

## サンプルの案内

| Day | 内容・詳しい実行手順 |
|---|---|
| 22〜23 | [helloの生成と実行](programs/README.md#helloasm--hellobin) |
| 25 | [1文字echo](programs/README.md#echo-charasm--echo-charbin) |
| 26 | [プロンプト付きecho](programs/README.md#prompt-echoasm--prompt-echobin) |
| 27 | [1文字コマンドの分岐](programs/README.md#one-char-commandasm--one-char-commandbin) |
| 28 | [1文字コマンドループ](programs/README.md#command-loopasm--command-loopbin) |
| 29 | [起動メッセージ](programs/README.md#boot-messagebin) |
| 30 | [行入力](programs/README.md#line-bufferbin) |
| 32 | [複数文字コマンドの比較](programs/README.md#word-commandbin) |
| 33 | [入力サブルーチン](programs/README.md#word-command-subroutinebin) |
| <a id="day-34-文字列比較を共通サブルーチンへ"></a>34 | [文字列比較の共通化](programs/README.md#word-command-comparebin) |
| <a id="day-35-複数文字コマンドを繰り返す"></a>35 | [複数文字コマンドループ](programs/README.md#word-command-loopbin) |
| <a id="day-36-echoコマンド"></a>36 | [echoコマンド](programs/README.md#day-36-echoコマンド) |
| <a id="day-37-small-asmの命令対応拡張"></a>37 | [small-asmの命令対応拡張](programs/README.md#day-37-アセンブリでメモリ操作とサブルーチンを書く) |
| <a id="day-38-small-asmのラベル対応"></a>38 | [small-asmのラベル対応](programs/README.md#day-38-ラベルでサブルーチンを呼ぶ) |
| <a id="day-39-small-asmの文字列と配置"></a>39 | [small-asmの文字列と配置](programs/README.md#day-39-命令と文字列を同じソースへ書く) |
| <a id="day-40-echoをasmへ移す"></a>40 | [echoを.asmへ移す](programs/README.md#day-40-echoをasmへ移す) |
| <a id="day-41-コマンド名と本文を分ける"></a>41 | [コマンド名と本文を分ける](programs/README.md#day-41-コマンド名と本文を分ける) |
| <a id="day-42-メモリ上の1行を保持表示置換する"></a>42 | [メモリ上の1行を保持・表示・置換する](programs/README.md#day-42-メモリ上の1行を保持表示置換する) |
| <a id="day-43-1行をファイルへ保存読み込みする"></a>43 | [1行をファイルへ保存・読み込みする](programs/README.md#day-43-1行をファイルへ保存読み込みする) |
| <a id="day-44-別プログラムを起動して親へ戻る"></a>44 | [別プログラムを起動して親へ戻る](programs/README.md#day-44-別プログラムを起動して親へ戻る) |
| <a id="day-45-shellとeditorを分ける"></a>45 | [shellとeditorを分ける](programs/README.md#day-45-shellとeditorを分ける) |
| <a id="day-46-名前を指定する1行保存読み込み"></a>46 | [名前を指定する1行保存・読み込み](programs/README.md#day-46-名前を指定する1行保存読み込み) |
| <a id="day-47-shellからeditorへ名前を渡す"></a>47 | [shellからeditorへ名前を渡す](programs/README.md#day-47-shellからeditorへ名前を渡す) |
| <a id="day-48-メモリ上の複数行編集"></a>48 | [メモリ上の複数行編集](programs/README.md#day-48-メモリ上の複数行編集) |
| <a id="day-49-複数行の保存と復元"></a>49 | [複数行の保存と復元](programs/README.md#day-49-複数行の保存と復元) |
| <a id="day-50-仮想ディスクのブロック入出力"></a>50 | [仮想ディスクのブロック入出力](programs/README.md#day-50-仮想ディスクのブロック入出力) |
| <a id="day-51-媒体の初期化と一覧"></a>51 | [媒体の初期化と一覧](programs/README.md#day-51-媒体の初期化と一覧) |
| <a id="day-52-名前付きファイルの保存読み込み削除"></a>52 | [名前付きファイルの保存・読み込み・削除](programs/README.md#day-52-名前付きファイルの保存読み込み削除) |
| <a id="day-53-自作fsで複数行を保存読み込み"></a>53 | [アセンブリソースをincludeで分ける](programs/README.md#include-demo)・[自作FSで複数行を保存・読み込みする](programs/README.md#disk-multiline-editor) |

## 個別の練習コード

個別の練習コードも同じようにコンパイルして実行できます。

```sh
cc notes/008-ldb-test.c -o /tmp/008-ldb-test
/tmp/008-ldb-test
```

```sh
cc notes/009-stb-test.c -o /tmp/009-stb-test
/tmp/009-stb-test
```

```sh
cc notes/011-stdi-test.c -o /tmp/011-stdi-test
/tmp/011-stdi-test
```

```sh
cc notes/012-inc-dec-test.c -o /tmp/012-inc-dec-test
/tmp/012-inc-dec-test
```

```sh
cc notes/013-mov-test.c -o /tmp/013-mov-test
/tmp/013-mov-test
```

```sh
cc notes/014-push-test.c -o /tmp/014-push-test
/tmp/014-push-test
```

```sh
cc notes/015-pop-test.c -o /tmp/015-pop-test
/tmp/015-pop-test
```

```sh
cc notes/016-add-sub-test.c -o /tmp/016-add-sub-test
/tmp/016-add-sub-test
```

```sh
cc notes/017-cmp-test.c -o /tmp/017-cmp-test
/tmp/017-cmp-test
```

```sh
cc notes/018-jump-jz-test.c -o /tmp/018-jump-jz-test
/tmp/018-jump-jz-test
```

```sh
cc notes/019-jnz-test.c -o /tmp/019-jnz-test
/tmp/019-jnz-test
```

```sh
cc notes/020-calli-ret-test.c -o /tmp/020-calli-ret-test
/tmp/020-calli-ret-test
```

```sh
cc notes/021-binary-loader-test.c -o /tmp/021-binary-loader-test
/tmp/021-binary-loader-test
```

```sh
cc notes/024-syscall-read-char-test.c -o /tmp/024-syscall-read-char-test
printf A | /tmp/024-syscall-read-char-test
```

## 学習の型

新しい命令を見たら、次の3つの目線で分けます。

```text
1. アセンブリを書く人の目線
2. 命令をdecodeするVMの目線
3. 実際に値を動かすCコードの目線
```

例:

```asm
LDB R0, [R1]
```

```text
Assembly        C
R0              regs[0]
R1              regs[1]
[R1]            memory[regs[1]]
LDB R0, [R1]    regs[0] = memory[regs[1]]
```

この置き換えを手で追う練習用の短いガイドが [vm-builder-eye-practice.md](vm-builder-eye-practice.md) です。

命令タイプと命令一覧は [manual/instruction-types.md](manual/instruction-types.md)、各命令の仕様は [manual/specs/](manual/specs/) にあります。

## ライセンスと出典

コードと文書は [MIT License](LICENSE) で公開します。

参考にしている教材や記事は [ATTRIBUTION.md](ATTRIBUTION.md) にまとめています。

GitHub公開前の確認手順は [PUBLISHING.md](PUBLISHING.md) にまとめています。
