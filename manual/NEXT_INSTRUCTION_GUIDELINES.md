# 今後の命令追加ガイドライン

この文書は、次の命令やVM機能をどの順番で追加するかを整理するためのガイドラインです。

ブログ記事では、次に実装する命令候補として `ADD`, `SUB`, `CMP`, `JUMP`, `JZ` を挙げている。

一方で、既存教材の lesson 04 `os.asm` を参考にすると、OSらしい処理には `CALLI`, `RET`, `JPI`, `JPZI`, `JPNZI`, `JPUI`, `JPNUI` も必要になる。

この2つは矛盾ではなく、目的が違う。

```text
ブログの学習順:
  計算する
  比較する
  分岐する
  ループやif文の形を作る

OS機能へ進む順:
  自作OSに必要な命令を小さくそろえる
  関数呼び出しと戻り
  条件分岐
  syscall拡張
```

lesson 04 は今回の企画でそのまま移植する対象ではない。

今回の企画では、既存教材を「後から照合する参考資料」として扱い、現在のVM仕様に合わせて一から手書きで作る。

## 基本方針

Day 16 から Day 20 までは、ブログ記事とのつながりを優先する。

Day 16 以降は、まず `ADD`, `SUB`, `CMP`, `JUMP`, `JZ` の流れで進める。

理由は、ここで「CPUが上から順番に実行するだけの機械」から、「条件によって流れを変えられる機械」へ変わるから。

```text
MOVI / MOV / LDB / STB / PUSH / POP:
  値を置く、読む、書く、退避する

ADD / SUB:
  値を計算する

CMP:
  値を比べて条件フラグを作る

JUMP / JZ:
  PCを書き換えて実行順序を変える
```

## 現在地と次の候補

現在はDay 47のshellからeditorへの名前転送まで実装・検証を完了している。

Day 32でhelp / quitの比較、Day 33で入力サブルーチン、Day 34で比較サブルーチン、Day 35で複数文字コマンドループを追加した。help / unknown後は再入力し、quitで終了する。保存上限の63 byteを超えてもLFまで消費し、CRは読み捨てる。CR単独では行を確定しない。

Day 36でecho、Day 37でsmall-asmの12命令対応、Day 38で固定長命令列のラベル解決を追加済み。Day 39でASCIIの0終端文字列、.align 4、MOVIのラベル参照を追加し、最小表示例まで確認した。Day 40でechoの.asm移行を完了。70命令と8文字列を421 byteへ詰めて配置し、固定バッファ0x500との非重複と既存echoの54ケースを確認した。絶対配置指示の追加は不要だった。Day 41でコマンド名と本文の分割を追加し、分割14ケース・入出力74ケースを確認した。

Day 42で入力と編集のバッファを分けた1行編集、Day 43で固定名line.txtへの保存・読み込み、Day 44で子プログラムの起動と親への復帰、Day 45でshell / editorの分離を実装した。Day 46ではnamed-editorで保存・読み込み先の名前を選べるようにし、Day 47ではargument-shellから独立した子のargument-editorへ起動名を渡し、明示save/loadの既定名として使えるようにした。起動時の本文は空で、自動loadは行わない。

次の候補は段階Kの行単位の複数行編集。行のメモリ表現・行数/長さ/総容量・編集コマンド・保存形式を先に定義する。詳細仕様と実装は未着手で、画面制御は後の段階へ分ける。進行方針は[技術ロードマップ](../ROADMAP.md)を参照する。新しいVM命令は必要になった時点で追加する。

ブログの説明順は `articles/ROADMAP.md`、作業再開点は [HANDOFF.md](HANDOFF.md) を参照する。以下のDay 16〜20の記述は、実装済みの基本命令を追加した順序と設計方針の記録として残す。

### Day 16: ADD / SUB

まずはレジスタ同士の足し算と引き算を追加する。

```asm
ADD R0, R1
SUB R0, R1
```

成功条件は小さくする。

```text
R0 = 10
R1 = 3
ADD R0, R1
=> R0 = 13

R0 = 10
R1 = 3
SUB R0, R1
=> R0 = 7
```

この段階では、条件分岐用のフラグ更新は必須にしない。必要なら、計算結果が `0` のときだけ `zero flag` を立てるところまでに留める。

### Day 17: CMP と zero flag

次に、値を比較する命令を追加する。

```asm
CMP R0, R1
```

`CMP` はレジスタの値を直接書き換えない。内部的には `R0 - R1` のように比較し、その結果を条件フラグへ反映する。

最初に使うフラグは `zero flag` だけでよい。

```text
R0 == R1 なら zero flag = 1
R0 != R1 なら zero flag = 0
```

このリポジトリの学習VMでは、まず `VM` 構造体に `zero_flag` を追加する方針にする。

```c
bool zero_flag;
```

元教材の `emu.py` は `CR` レジスタの下位ビットで Zero / Overflow / Underflow を管理しているが、最初から `CR` 全体を導入しない。ブログ向けには `zero_flag` を明示した方が読みやすい。

### Day 18: JUMP / JZ

次に、PCを書き換える命令を追加する。

```asm
JUMP 0x20
JZ 0x20
```

`JUMP` は無条件に `PC` を変更する。

`JZ` は `zero_flag == true` のときだけ `PC` を変更する。

この2つが入ると、次のような流れを作れる。

```asm
MOVI R0, 3
loop:
DEC R0
CMP R0, R1
JZ end
JUMP loop
end:
HALT
```

## 名前の使い分け

ブログでは、読者に伝わりやすい名前として `JUMP` / `JZ` を使ってよい。

ただし、既存教材の lesson 04 では次の名前が使われている。

```text
JPI    immediate addressへ無条件ジャンプ
JPZI   zero flagが立っていたら immediate addressへジャンプ
JPNZI  zero flagが立っていなければ immediate addressへジャンプ
JPUI   underflow flagが立っていたら immediate addressへジャンプ
JPNUI  underflow flagが立っていなければ immediate addressへジャンプ
CALLI  return addressをpushして immediate addressへジャンプ
RET    stackからreturn addressをpopしてPCへ戻す
```

今後の文書では、次の対応にする。

```text
ブログ上の名前    VM内部またはOS教材寄りの名前
JUMP              JPI
JZ                JPZI
JNZ               JPNZI
CALL              CALLI
RET               RET
```

ブログで `JUMP` / `JZ` と書く場合でも、仕様書では「現在のVMでは immediate address を使うので、内部的には `JPI` / `JPZI` 相当」と明記する。

## CALLI / RET の扱い

`CALLI` / `RET` は重要だが、`ADD`, `SUB`, `CMP`, `JUMP`, `JZ` より後に回してよい。

理由は、関数呼び出しは次の要素を同時に理解する必要があるため。

```text
PC
return address
stack
PUSH / POP
関数の入口と出口
```

先に `JUMP` / `JZ` で「PCを書き換える」ことに慣れてから、`CALLI` / `RET` へ進む。

推奨順は次の通り。

```text
Day 16: ADD / SUB
Day 17: CMP / zero flag
Day 18: JUMP / JZ
Day 19: JNZ
Day 20: CALLI / RET
Day 21: 外部バイナリローダー
Day 22以降: 自作OSで必要になった命令やsyscallを追加
```

## 条件フラグの段階的な扱い

最初に入れるフラグは `zero_flag` だけにする。

```text
zero_flag:
  直前の比較結果が0なら true
  それ以外なら false
```

その後、自作OS側で `JPUI` / `JPNUI` 相当の分岐が必要になった時点で `underflow_flag` を追加する。

```text
underflow_flag:
  引き算の結果が0未満になったら true
  それ以外なら false
```

`overflow_flag` と `CR` レジスタは、さらに後でよい。

```text
第1段階: bool zero_flag
第2段階: bool underflow_flag
第3段階: flags構造体
第4段階: CRレジスタへ統合
```

## 新しい命令を追加するときの作業単位

今後も、1回の追加では次の4点をそろえる。

```text
1. manual/specs/NNN-name.md
2. notes/NNN-name-test.c
3. manual/test-code-explanations/NNN-name-test.md
4. manual/instruction-types.md と manual/README.md の更新
```

統合VM `notes/vm.c` へ入れるのは、個別テストが通った後にする。

ブログ記事では、すべての内部事情を一度に説明しない。各回の主題に関係する分だけ説明する。

```text
ADD / SUB回:
  レジスタ同士の計算に集中する

CMP回:
  比較とzero flagに集中する

JUMP / JZ回:
  PC変更と条件分岐に集中する

CALLI / RET回:
  return addressとstackに集中する
```

## 判断ルール

迷ったら、次の優先順位で決める。

```text
1. ブログ記事の読者が前回から自然に理解できる順番か
2. 1命令または1概念だけを小さくテストできるか
3. 既存の `notes/vm.c` に無理なく統合できるか
4. 自作OS、自作シェルへ進む足場になるか
```

短期的にはブログの学習順を優先する。

中期的には、自作OSを一から書くための入力、分岐、syscall、外部バイナリ実行へ進む。
