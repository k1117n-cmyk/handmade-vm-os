# Day 46: 名前付き1行保存のテスト

2026-11-24、[仕様046](../specs/046-named-line-storage.md)の承認後に部品確認・VM統合・新サンプルの検証を行った。
新しいnamed-editorは直接またはhost側monitorから起動する。旧shellのeditは旧editorを起動し、名前転送は行わない。

## 使うコマンド

```sh
make run-named-editor
make test-named-line-storage-parts
make test-named-line-storage
```

操作例はset first → save a.txt → set second → save b.txt → load a.txt → show → load b.txt → show → quit。
save/loadの名前を省略するとline.txtを使い、直前に選んだ名前は記憶しない。
名前はASCII英数字で始まる1〜31 byte、残りは英数字・`.`・`_`・`-`。本文は0〜63 byte。
load失敗時は編集中の内容を保持し、saveは直接上書きする。書き込み途中の失敗で旧ファイルの保持は保証しない。

## 部品152ケースを先に確認する

notes/named-line-storage.hはsave_named_line / load_named_lineを提供する。
入力はVMメモリ・メモリ容量・本文アドレス・名前アドレス、結果は成功0/失敗1。
名前用32 byteと本文用64 byteの領域全体を検査し、名前はhost側へコピーする。
saveは本文の終端とCR/LF不在も検査してからファイルを開く。
loadは最大64 byteを一時領域へ読み、内容とEOF・read・close成功を確認した後に本文と終端0を置換する。

notes/046-named-line-storage-test.cを部品だけでビルドし、152ケースを確認した。
本文とI/Oの38ケースに、名前・名前アドレス・重なり・文法の114ケースを追加した構成である。

- 本文0/63/64 byte、終端不足、CR/LF、最初のNUL、UTF-8とraw byte、アドレス0・末尾・範囲外・UINT32_MAX。
- 名前0/1/31/32 byte、終端不足、先頭と後続の文法、名前アドレス0・末尾・範囲外、本文と名前の重なり。
- 欠落ファイル、open/read/close失敗、部分write、空ファイル、長いファイル、不正な保存本文。
- saveで全メモリを保持し、load失敗でも全メモリを保持すること。load成功時は本文と終端0だけを書き換えること。
- open前の引数検証と、open成功数・close数の一致。

部品だけの実行では、小さなメモリ容量0〜63 byteに対する128呼び出しも追加で検査した。
これはループ内の補助assertで、152ケースの件数には含めていない。
stdioはテスト内だけで置換し、close失敗でも実際のcloseを行う。ファイル操作はすべて一時ディレクトリ内で行う。

## VM統合後も同じ152ケースを確認する

単体通過後、notes/vm.cへSYSCALL 9（save）と10（load）を追加した。
R0に本文アドレス、R1に名前アドレスを渡し、戻りR0へ成功0/失敗1を返す。R1〜R7、SP、zero flag、runningは保持する。

同じテストを-DNAMED_STORAGE_VM_TESTでビルドし、fetch/decode/execute経由で152ケースを確認する。
一時配置した命令はfetch後に元のbyteへ戻してからexecuteするため、テスト命令の書き込みとsyscallによるメモリ変更を混同しない。
期待する全メモリ、R1〜R7、SP、フラグ、running、fetch後のPCを照合する。
is_childはケースごとに切り替え、子でも保存機能を使えることと状態保持を確認する。

## 新editorの入出力157ケース

tools/test-named-line-storage.pyは、stdout全文、空stderr、終了コード0と、一時ディレクトリのファイル名一覧・全本文を固定期待値で照合する。
未知の名前へ誤って保存した場合も、ファイル名一覧の不一致で検出する。

旧editorの入力・set/show・help/quit・空内容・短縮・NUL・CRLF・UTF-8の規約を、新editorでも確認する。
加えて、2ファイルの選択保存/復元、名前なしline.txt、名前付きline.txtとの共有、名前の文法と31/32 byte境界を確認する。
失敗後の操作継続、ロード失敗時の保持、未保存終了と起動時の空内容、EOF、自動保存/読み込みをしないことも対象。
1000回の名前付き操作、monitorへの復帰と再起動も確認した。

入力は0x800〜0x83Fに保存し、超過とNULを0xA00/0xA01に記録する。
read_lineは保存バッファの上限後も入力をLFまで消費し、入力ストリームから先頭コマンドのsave/loadを追跡する。
63 byteを超えるsave/load行は失敗通知に戻し、切り詰めたコマンドや名前でファイルを操作しない。60空白＋save aはSave failed.となる。
prepare_nameは入力状態を検査し、末尾の半角空白を除いた名前を0x840へコピーする。内部空白と31 byte超過は拒否し、残りの名前文法はhost部品でも検査する。
次の入力行では超過・NUL検出状態をリセットする。

旧実行[8]の失敗後、コマンド名が入力バッファで途切れた場合をUnknown commandとする仕様追記とテスト変更を行ったが、未承認として撤回した。
監査修正で入力段落を開始時仕様へ戻し、60空白＋save aもSave failed.としてファイル不変を検査する実装へ修正した。
条件付き合格後の修正では、その66 byte行と重複した独立ケースを59空白の65 byte行へ変更し、64/65/66 byteの異なる入力を検査する。
旧truncated command remains unknownケースの挙動・名称は現行仕様の説明として使わない。現在の独立ケース名は59 spaces save fails without changing filesである。

## 配置・再生成・回帰

| 項目 | 実測値 |
|---|---|
| 命令 | 296命令、1184 byte |
| 文字列 | 16個、366 byte |
| bin全体 | 1550 byte、末尾の次0x60E<=0x800 |
| 入力 | 0x800〜0x83F |
| 名前 | 0x840〜0x85F |
| 編集本文 | 0x900〜0x93F |
| 入力状態 | 0xA00/0xA01 |

最初のbuild[6]はhelp文字列のソース1行が既存assemblerの行長上限を超えて失敗した。
helpを2文字列に分けて順に表示することで同じ出力を保ち、build[7]で生成した。assembler本体は変更していない。
read_lineのコメント修正後も[11]で再生成し、[15]でbin全byte一致を確認した。
テストは文字列の全byteとSYSCALL 4/5/9/10の配置を検査し、6/8が新editorにないことも照合する。

既存Day 45回帰セットは着手時[1]と統合後[10]に通過し、自己テスト[12]・既存cmp[13]も通過した。
旧実行[15]の別ビルドVM・通常入口の確認は監査修正前のbinに対するもの。条件付き合格後は、現行の1550 byte binで別ビルドVM・make run-named-editor・保存本文一致・59/60空白の失敗処理を再実行して通過した（wp/codex-day46-conditional-log-04.txt / 05.txt）。
第25回本文も変更していない。新editorの実装済みと、第26回の原稿未作成を区別して記録した。

開始基準はwp/codex-day46-start.json、コマンド全文・終了コード・stdout/stderrはwp/codex-day46-evidence.json。
生ログはwp/codex-day46-log-01.txt以降、報告はwp/codex-completion-report.mdに保存する。

条件付き合格後の最終確認はwp/codex-day46-conditional-evidence.jsonを参照。ケース定義の重複照合（VM未実行）は02.txt、部品152・VM152・I/O157件の生ログは03.txtに保存。
