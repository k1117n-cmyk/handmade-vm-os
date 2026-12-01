# Day 47: 段階J・shellからeditorへ名前を渡す（承認済み）

## 状態・対象・完了条件

2026-12-01、仕様案を作成後、ユーザーが推奨12項目を会話で承認し、そのまま進めるよう指示した。
下表の推奨案をすべて採用する。対象は部品確認・VM統合・サンプル生成・入出力検証・回帰確認と文書更新。
記事作成・公開・コミットは対象外。最小仕様にユーザー判断を要する未決事項はない。
従来のDay表記を引き継ぎ、Day 47とする。記事番号は別に扱う。

成功条件は、新shellの`edit memo.txt`で独立した子へ名前をコピーし、
子の明示`load` / `save`でmemo.txtを読み書きした後、親のCommand>へ戻れること。
本文は0〜63 byte。引用符・複数引数・複数行・任意プログラム起動・自動保存は対象外。

## 出発点と保持する約束

基準は[機械状態](000-machine-state.md)、[引数分割](041-command-arguments.md)、
[固定子起動](044-program-launch.md)、[shell/editor分離](045-shell-editor.md)、
[名前付き保存](046-named-line-storage.md)。

- 1 MiBメモリ、8レジスタ、PC=0、SP=0x100000、zero flag=falseを継承する。
- 現行shellはeditの非空引数を拒否し、SYSCALL 8で固定editor.binを起動する。
- 現行named-editorは直接またはmonitorから起動し、名前なしsave/loadはline.txt。
  指定名は操作ごとで、名前を記憶しない。shellからは起動できない。
- SYSCALL 6/8の子は全レジスタ0から始まる。親子のメモリは独立し、同期実行する。
  子の正常HALTで親R0=0、その他の停止・起動失敗で1。親の他の状態を保持する。
- SYSCALL 4/5/9/10と既存6/8、未実装7の診断は変更しない。
  既存サンプル・テストのbyteと期待値を保持する。
- 保存の名前文法、host作業ディレクトリ直下、load失敗時保持、直接上書きの制限は046を継承する。

## 承認した12項目と比較案

2026-12-01、以下の推奨案をすべて採用した。比較案は判断の記録として残す。

| # | 判断事項 | 推奨案 | 比較案・理由 |
|---|---|---|---|
| 1 | 新サンプル | argument-shell.asm/.binとargument-editor.asm/.binを追加。旧shell/editor/named-editorを保持 | 旧shellやnamed-editorの拡張は既存の引数拒否・既定名の約束を変える |
| 2 | 起動対象と入口 | 新SYSCALL 11（命令byte 60 00 00 0B）で固定programs/argument-editor.binを同期起動 | 8の拡張は旧規約を変える。実行パスをVMから渡す汎用起動は範囲が広い |
| 3 | 親の入力 | R0に名前用32 byte領域のアドレス。空文字列は名前なし、それ以外は046と同じ1〜31 byte | R0=0を名前なしの特別値にするとアドレス0の文字列を渡せなくなる |
| 4 | 転送方法・場所 | host一時領域へ検証コピー後、ロード済み子の0xB00へ名前と終端0をコピー | 親ポインタ値だけでは独立した子メモリを参照できない。共有メモリは導入しない |
| 5 | 子の初期状態 | R0=0xB00、R1〜R7=0、PC=0、SP=0x100000、zero flag=false。0xB00の32 byteはゼロ埋め後コピー | 全レジスタ0と固定位置だけでもよいが、引数の所在を入口レジスタで示す |
| 6 | 子ロード容量 | 新入口だけ4〜0xB00 byte、上限超過は失敗。6/8の4 byte〜1 MiBを保持 | 1 MiBまでロードしてから引数を重ねる案はコード・データ破壊を検出できない |
| 7 | 名前なし・既定名 | edit単独/半角空白だけならline.txt。名前付きならその起動名をsave/loadの既定名として保持 | 起動名を毎回指定させる案では転送した名前を操作に生かしにくい |
| 8 | editorの名前付き操作 | save other.txt / load other.txtはその操作だけ別名を使う。起動時の既定名を更新しない | 最後の操作名を既定名にすると失敗時の名前更新も新たに決める必要がある |
| 9 | 起動時load・欠落ファイル | 本文は空で起動し、自動loadしない。明示loadで欠落ならLoad failed.、空または現在の本文を保持 | 自動loadで既存ファイルを開く案は便利だが、欠落とI/Oエラーの起動処理が増える |
| 10 | shell入力の拒否 | editの行で超過・NULならEditor failed.。不正文法も同じ。子を起動しない | Unknown command案も可能。起動要求の失敗を既存の起動失敗通知にそろえる |
| 11 | 配置 | 両新サンプルの命令・文字列末尾の次<=0x800。入力0x800、名前作業0x840、本文0x900、入力状態0xA00/0xA01。子の起動名0xB00、既定名0xB20（各32 byte） | 旧0x500上限では名前検証の追加余地が少ない。既存サンプルの配置は保持する |
| 12 | 復帰・子からの起動 | 6/8と同じ0/1・親状態保持・同期実行・解放。子から6/8/11はファイルopenや子確保なしで1 | 多重起動・任意終了値は別機能とする |

## 操作と入力

新shellはCommand>、新editorはEditor>。旧shellのhelp/echo/run/quitと通知を継承し、
editのhelp行だけ`edit [name]: start argument-editor.bin`へ置換する。
help/run/quitの非空引数は従来どおりUnknown command。

editは先頭・区切り・末尾の半角空白を除き、残り全体を名前として扱う。
空なら名前なし。内部空白・タブ・引用符・パス・非ASCII・32 byte以上を拒否する。
CRは既存どおり無視する。read_lineはLFまで消費し、63 byteを超える行・NULを記録する。
editは保存済みの切り詰めたコマンドで判定せず、046のsave/load同様、消費した入力から
先頭空白に続く完全なeditトークンを識別する。例えば60空白＋edit aでもEditor failed.。
editxはUnknown command。その他のコマンドの入力規約は旧shellを継承する。
途中EOFは起動せず、既存input EOFの停止規約に従う。

子の起動時は最初のsyscallより前に起動名を既定名領域へコピーし、本文を空にする。
直接/monitor起動時のR0=0はこの新editorの「引数なし」入口とし、line.txtを既定名にする。
SYSCALL 11経由ならR0=0xB00からhost検証済みの名前をコピーする。
この2種類以外の入口状態はABIの保証対象外とする。
正規のhost起動入口は必ず事前検証し、直接起動はR0=0に限定する。

新editorのhelpの保存2行は次の通り（各行LF）。他の行は046から継承する。

```text
save [name]: write the stored line (default: startup name or line.txt)
load [name]: read the stored line (default: startup name or line.txt)
```

名前なし操作も既定名文字列をR1へ渡してSYSCALL 9/10を使う。
明示名の正規化・超過/NUL拒否、set/show/quit、本文0〜63 byte、通知は046を継承。
save/load失敗で既定名と本文を保持する。quit/EOFで自動保存しない。
子HALTのCPU halted.の後、親はEditor finished.を表示してCommand>へ戻る。
子実行エラー・EOFなら既存の診断の後Editor failed.。共有入力がEOFのままなら親も停止する。

操作例（入力の順序。自動loadしないので最初のshowは空）:

```text
edit memo.txt
show
load
show
set hello
save
quit
edit memo.txt
load
show
quit
quit
```

最初のloadでmemo.txtが欠落していても子は続行し、saveでhelloの5 byteを作成する。
再起動した子は空から始まり、明示load後にhelloを表示する。

## SYSCALL 11の検証・保持規約

1. is_childなら即1。親ではR0の32 byte領域全体がメモリ内か減算で検査する。
   アドレス0も通常の有効アドレス。NULが32 byte以内に必要で、空または046の名前文法のみ。
   syscallでは空白を除去しない。親領域を書き換えずhostの32 byte一時領域へコピーする。
2. 引数検証後だけ子を確保・ゼロ初期化する。固定子binを4〜0xB00 byteでロードし、
   超過の末尾確認・read・closeまで成功してから0xB00へコピー、R0を設定する。
   起動処理は本文ファイルを開かず、保存系syscallを呼ばない。
3. 子は独立した1 MiBメモリと下向きスタック、共有標準入出力・作業ディレクトリを持つ。
   HALTのみ成功0、ロード・確保・実行失敗は1。確保済みの子は全経路で1回解放する。
4. 親はR0だけ0/1へ変更。R1〜R7・全メモリ・SP・zero flag・running・is_childを保持し、
   fetch後のPCで再開する。syscall自身は通知を出さず、実行中の子の既存診断は継承する。
   時間制限は設けず子が停止するまで親は待つ。

## 実装範囲と確認順序

| 段階 | 対象と確認 |
|---|---|
| 仕様確定 | 2026-12-01、推奨12項目の承認を反映済み |
| 部品 | notes/program-launch.hの新固定ローダーと名前コピー部品、notes/047-editor-name-transfer-test.c（新規）。空/1/31/32 byte、終端不足、文字種、アドレス0/末尾/範囲外/UINT32_MAX、ロード4/0xB00/0xB01 byte、open/read/close/末尾確認失敗を確認。既存入口を保持 |
| VM統合 | notes/vm.cへ11を追加。全レジスタと親メモリ保持、子の初期状態とコピー領域外保持、正常/異常/EOF、確保失敗、全経路の解放、子から6/8/11拒否を確認 |
| サンプル | 新argument-shell/editor.asmとbin、Makefileの新起動・テストターゲット、tools/test-editor-name-transfer.py（新規）。stdout全文・stderr・終了コード・ファイルbyteを固定期待値で照合 |
| 生成物 | 2つの新binを再アセンブルして全byte一致、命令/文字列数・サイズと各領域の非重複を実測。旧ソース/テスト/サンプルの開始時ハッシュを保持 |
| 実行・文書 | 既存回帰・自己テスト・別ビルドVM・monitor復帰・Makefile通常入口を確認後、README.md、programs/README.md、manual/README.md、instruction-types.md、test-code-explanations/047-editor-name-transfer.md、HANDOFF/WORKLOGへ実測を記録 |

新binの命令数・サイズ・新テスト件数は実装後の実測まで未定。成功済みの数字を先に割り当てない。
新editorのhelpがassemblerの1文字列上限を超える場合は、表示を保って複数.stringへ分ける。
small-asm・writer・旧テストの期待値は変更しない。

入出力確認には次を含める。

- 名前なしline.txt、名前付きmemo.txt、31 byte名、直接起動、明示別名のあとも既定名が保持されること。
- 起動時に既存ファイルを読まず、欠落/不正本文/ディレクトリへのload失敗後に編集・保存できること。
- 不正名・複数語・引用符・32 byte名・63/64 byte行・長い先頭空白・末尾空白・NUL・CRLF・途中EOF。
  不正editは子を起動せずファイルも変更しないこと。直後の正常editで入力状態がリセットされること。
- 子を終了・再起動すると本文が空で、名前もその起動引数に更新されること。1000回の初期化・解放。
- runは既存run-child.binを起動し、旧shellのeditは旧editorのままであること。
  新shellの失敗後継続、共有入力・EOF、monitorへの復帰。

実装時の最低回帰セットはHANDOFFのDay 46確認済み組み合わせを継承する。
仕様案作成時は文書のみで実行しなかった。実装では以下を実行する。

```sh
make test-named-line-storage-parts test-named-line-storage
make test-shell-editor-parts all test-shell-editor test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage test-line-copy test-line-editor test-command-split test-command-arguments test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

## 後に回す事項

起動時自動load、最後に使った名前への既定名変更、終了時保存確認、複数引数・引用符・エスケープ、
複数行、任意プログラム起動、任意終了値、多重起動・並行実行・時間制限、
仮想ディスク・自作FS、VM常駐OS、画面制御・raw mode、記事作成・公開・コミット。

## 部品入口と実装・検証結果（2026-12-01）

notes/program-launch.hのcopy_editor_name(memory, capacity, address, name)が
空名または046の名前文法を検証し、32 byteをゼロ埋めしてhostへコピーする。
検証失敗では入力メモリと出力先を保持する。load_argument_editor(memory, capacity)は
固定programs/argument-editor.binを最大0xB00 byteでロードし、引数領域に触れない。
既存load_child_program/load_editor_programの入口・上限は保持した。
notes/vm.cのlaunch_argument_editor(parent)は検証後に確保・初期化・ロードし、
0xB00へコピー、R0=0xB00を設定してrun、全経路で解放する。

部品はロード16・名前88ケースを先に確認し、VM統合後も同じ部品とVM経由37ケースが通過。
入出力は445ケース（editor直接157、shell経由156、起動名52、shell52、起動・復帰28）。
直接157のうち1件はmonitorによるeditorの再起動で、shell経由群へは重複計上しない。
各群のケース名の重複がないことも検査している。

| 新生成物 | 命令数 | 命令byte | 文字列数 | 文字列byte | 合計byte | 末尾の次 |
|---|---:|---:|---:|---:|---:|---|
| argument-shell.bin | 254 | 1016 | 14 | 287 | 1303 | 0x517<=0x800 |
| argument-editor.bin | 310 | 1240 | 18 | 408 | 1648 | 0x670<=0x800 |

両binとrun-childの再アセンブル全byte一致、保存本文の完全一致、旧ソース・旧テスト・旧binの開始時ハッシュ保持を確認。
Day 46の最低回帰セット、自己テスト、既存cmp、別ビルドVM、monitor復帰、Makefile通常入口も通過した。
最初の新規buildはassembler非対応のADD、続いてMOVで失敗し、対応済みのMOVI/CMP等で書き直した。
新I/O確認は長さ65/4096の表示名重複を区別し、fetch範囲外用の入力プログラムを実際にfetch失敗する形へ修正して再実行した。
別ビルド確認の一時ディレクトリへの依存ソース不足も補い、通常入口を再確認した。
既存テストの期待値は変更していない。新テストのケース追加・削除はせず、445件の定義を保持した。
開始基準wp/codex-047-start.json、実行記録wp/codex-047-evidence.json、生ログwp/codex-047-log-01.txt以降。
詳細は[解説](../test-code-explanations/047-editor-name-transfer.md)。記事作成・公開・コミットは未実施。
