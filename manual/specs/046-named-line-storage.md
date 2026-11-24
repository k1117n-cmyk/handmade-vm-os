# Day 46: editor内で保存・読み込み先の名前を選ぶ（承認済み）

## 状態・対象・完了条件

2026-11-24、ユーザーが仕様案の推奨案一式での継続を承認した。
下表の11項目をすべて採用し、部品確認・VM統合・新サンプル生成・入出力検証・文書更新を行う。
記事原稿・公開・コミット、段階J以降は対象外。

成功条件は、新しいeditorで1行を異なる2つの名前へ保存し、選んで復元できること。
本文は0〜63 byte。shellからの名前転送、複数行、仮想ディスク・自作FS、画面制御は含めない。

## 引き継ぐ仕様と現状

基準は[機械状態](000-machine-state.md)、[コマンド分割](041-command-arguments.md)、
[行編集](042-line-editor.md)、[保存](043-line-storage.md)、[shell/editor分離](045-shell-editor.md)。

- 1 MiBのbyteメモリ、R0〜R7、PC=0、SP=0x100000、下向きスタック、zero flagを維持する。
- notes/line-storage.hは固定line.txtを読み書きする。本文64 byte領域内のNULを検査し、ファイルは本文のみ0〜63 byte。
- SYSCALL 4/5はR0に本文アドレスを受け、成功0・失敗1。loadは検証成功後だけ置換し、失敗時は全メモリを保持する。
- saveは直接上書きで、書き込み開始後の失敗時に旧ファイルの保持を保証しない。
- 既存editorの入力は0x500、編集は0x600。save/loadの非空引数を拒否するので、この動作を無断で変えない。
- SYSCALL 6/8の固定起動、7の未実装、親子の独立メモリ・同期実行・子からの起動拒否は維持する。
- 新しい命令形式・assembler構文は追加しない。着手時点のVMと仕様一覧にはSYSCALL 9/10の定義がなかった。

## 承認済み仕様と比較案

2026-11-24に以下の推奨案をすべて採用。比較案は判断の記録として残す。

| 判断事項 | 推奨案 | 別案・理由 |
|---|---|---|
| サンプルと起動 | 新規programs/named-editor.asm / .binを直接またはhost側monitorから起動 | 既存editor.binを拡張するとDay 45の引数拒否・bin保持を変える。shellからの起動はJへ分ける |
| 名前の指定 | save [name] / load [name]。操作ごとに名前を指定し、現在の名前は保持しない | fileコマンドや名前の永続状態を追加すると失敗後の選択状態も説明する必要がある |
| 名前なしの操作 | 従来どおりline.txtへSYSCALL 4/5でsave/load | 常に名前を要求する案より既存操作を引き継げる。saveだけで前回の指定名へ書くことはない |
| 名前の文法 | 1〜31 byte。先頭はASCII英数字、以後はASCII英数字・`.`・`_`・`-` | 長さ拡張・非ASCII名・パスは後へ。先頭`.`、空名、空白、`/`、バックスラッシュ、引用符、タブを拒否 |
| 保存場所 | hostの作業ディレクトリ直下、既存名は直接上書き | 専用ディレクトリは作成・欠落時の規則が増える。無制限のhostパスは扱わない |
| 新しい入口 | SYSCALL 9で保存、10で読み込み。R0=本文、R1=名前、戻りR0=0/1 | 4/5を拡張すると既存呼び出しを変える。番号7と既存6/8は維持する |
| 本文・失敗 | 0〜63 byte、NUL・改行なし。load失敗時は全メモリ保持、saveは本文を変えない | 既存の保存形式を維持し、名前と本文の変化を分ける |
| 上書き失敗 | 検証を終えてから直接上書き。途中失敗時の旧ファイル保持は保証しない | 一時ファイル＋置換は保存方式の独立した仕様変更として後へ |
| 入力の正規化 | コマンド後の先頭・末尾の半角空白を除き、残り全体を1つの名前として検査 | 内部の空白や複数語は拒否。引用符・エスケープの解釈は導入しない |
| 長すぎる行・NUL | save/loadの入力行で63 byte超過またはNULを検出したら失敗。LFまで消費して続行 | 切り詰めた名前で別ファイルを操作しない。新editorのファイル操作だけの追加規則 |
| 配置 | 新サンプルの命令・文字列末尾の次<=0x800、入力0x800、名前0x840、編集0x900、入力状態0xA00 | 旧0x500上限を広げる代わりに既存サンプルは全byte保持する。増えたコードと名前領域を別に確保 |

ファイル名はhostの通常のファイル名として扱い、大文字小文字の同一視は追加しない。実際の同一視はhost側ファイルシステムに従う。
指定名line.txtは従来のline.txtと同じファイルである。通常のfopen相当の動作とし、シンボリックリンクの解決を独自には変更しない。
名前の文法制限はhostファイルシステム全体への隔離を保証するものではない。

## 新editorの操作

Editor>とText>、help/set/show/quit、起動時の空内容・明示load・quit/EOFで自動保存しない扱いはDay 45を引き継ぐ。
echo/run/editを受け付けず、help/show/quitの非空引数はUnknown commandとLF。
set単独は次の行、同じ行の本文最大59 byte、次の行なら63 byte。本文はUTF-8もbyte列として扱う。

| 操作 | 推奨する動作 |
|---|---|
| save / load（末尾に半角空白だけも同じ） | line.txtへの従来の操作 |
| save memo.txt / load memo.txt | 指定名へ保存・指定名から読み込み |
| save a b / load ../memo.txt / save "memo.txt" | 名前が不正なのでSave failed. / Load failed.とLF。ファイルを開かない |
| save memo.txt のあとにsave | line.txtへ保存。memo.txtを現在の名前として保持しない |
| save/loadの長すぎる行・NULを含む行 | 対応する失敗通知。本文・ファイルを変えずEditor>へ戻る |
| ファイルのI/O失敗 | 対応する失敗通知。VMを止めずEditor>へ戻る |

成功通知はSaved. / Loaded.とLF、quitはGoodbye from editorとLFの後にHALT。
helpはDay 45のeditor helpのsave/loadの2行だけを次へ置換する案。

```text
save [name]: write the stored line (default: line.txt)
load [name]: read the stored line (default: line.txt)
```

read_lineは各入力行の開始時に超過・NUL検出状態をクリアし、LFまで入力を消費する。
CRは従来どおり無視する。save/load以外のset等では従来の63 byte保存・最初のNULまでの処理を維持する。
save/loadでは名前の正規化より前に入力状態を検査するため、長い先頭空白や末尾空白でも切り詰めた行を操作に使わない。
標準入力EOFでは既存SYSCALL 2がVMを停止し、自動保存しない。ファイルEOFとは区別する。

## SYSCALL 9/10の呼び出し規約

- R0は本文用64 byte領域、R1は名前用32 byte領域の先頭。両方の領域全体がVMメモリ内であることを減算による境界検査で確かめる。
- 名前は32 byte以内に終端NULが必要。長さ1〜31 byteと文法をhost側でも検査し、host側32 byte一時領域へコピーする。
- 保存は本文も64 byte以内のNULとCR/LF不在を検査し、すべての引数検証が済むまでファイルを開かない。
- R0/R1が指す領域の重なり自体は禁止しない。名前を先にhost側へコピーし、loadはファイル検証・close成功後だけ本文と終端0をコピーする。
- saveはwb相当。本文のみを書き、全byteのwriteとcloseの成功で0。空内容は0 byteファイルになる。
- loadは最大64 byteを一時領域へ読み、0〜63 byteでEOF、read/close成功、NUL/CR/LF不在のときだけ置換する。64 byte以上は切り捨てず失敗。
- 成功0・失敗1をR0へ返し、R1〜R7、SP、zero flag、runningを保持する。PCは通常のfetch後の値で続行する。
- syscall自身は画面出力しない。アドレス・名前・本文の不正も失敗1として返し、VMを停止しない。
- saveは全メモリを保持。load失敗時も全メモリを保持。load成功時は本文とその直後の終端0だけを置換し、終端以後の消去は要求しない。
- 子VMからも4/5と同じく利用可能。新しい子の起動機能は追加しない。

## 配置と生成物の約束

| 領域 | 新named-editorでの配置 |
|---|---|
| 命令・文字列 | 0x000〜、末尾の次<=0x800 |
| 行入力 | 0x800〜0x83F、63 byte＋終端0 |
| 正規化した名前 | 0x840〜0x85F、31 byte＋終端0 |
| 編集内容 | 0x900〜0x93F、63 byte＋終端0 |
| 入力状態 | 0xA00=超過、0xA01=NUL検出。各byteの0/1 |
| スタック | 0x100000から下向き |

名前と本文を別領域へ置く。番号・配置は上表の承認済み規約に従う。
新binの命令数・文字列数・サイズは実装後に実測する。新asmからの再生成binとの全byte一致を確認する。
保存ファイルは本文のみ0〜63 byteで、期待byte列と一致させる。旧editor.bin（965 byte）・shell.bin（827 byte）と旧サンプルは開始時のbyteを保持する。

## 実装の変更範囲

| 対象 | 変更理由 |
|---|---|
| このカード | ユーザー判断を反映し、部品入口・検証対応を確定してから実装 |
| notes/named-line-storage.h（新規） | 名前付き保存・読み込み部品。旧line-storage.hの入口と規約は維持 |
| notes/046-named-line-storage-test.c（新規） | 単体確認の後、同じ操作をVM経由で確認 |
| notes/vm.c | 既存入口を変えず新SYSCALL 9/10を追加 |
| programs/named-editor.asm / .bin（新規） | 名前指定に対応する別サンプル |
| tools/test-named-line-storage.py（新規） | 入出力全文、ファイルbyte、メモリ配置と再生成一致を照合 |
| Makefile | 生成、部品・統合テスト、直接起動run-named-editorの入口を追加 |
| README.md、programs/README.md、manual/README.md、manual/instruction-types.md、新解説 | 検証後に実行手順・仕様入口・実測を記載 |
| ROADMAP.md、articles/ROADMAP.md、HANDOFF、WORKLOG | 検証した到達点と次の候補を反映 |

既存shell/editor、run-child、旧テストの期待値、small-asm、writerは変更しない。
SYSCALL 8の起動先をnamed-editorへ変えず、Jのshell経由起動・引数転送は別の仕様カードで決める。
上表の範囲で実装・検証する。

## 承認後の実装順序・検証条件

1. 承認された仕様と部品の入口・保持状態・期待結果をこのカードに確定する。
2. 単体部品で名前0/1/31/32 byte・終端不足・文法・アドレス境界と桁あふれ・領域の重なり、本文0/63/64 byte・NUL/CR/LFを確認する。
3. open/read/write/close失敗、部分write、ファイルの欠落・長さ超過・不正内容を再現する。不正引数でopenしないこと、load失敗で全メモリ保持、saveで全メモリ保持、成功時の変更範囲と資源解放を確認する。
4. 単体確認後にVMへ統合。同じ操作をfetch/decode/execute経由で確認し、R0以外のレジスタ・SP・フラグ・running・復帰PCとメモリを照合する。
5. 新サンプルを生成し、次の操作列・失敗列をstdout全文・stderr・終了コード・ファイルbyteで自動照合する。
   - set first → save a.txt → set second → save b.txt → load a.txt → show（first）→ load b.txt → show（second）。
   - 名前なしsave/loadはline.txt、直前の名前を保持しないこと、名前を指定したline.txtとの共有。
   - 空・最大長、先頭末尾の半角空白、内部空白・複数語・タブ・引用符・非ASCII・パスの拒否。
   - 入力上限超過・NUL・CRLF・EOF、save/load失敗後の操作継続と編集内容保持、未保存終了・再起動時の空内容。
   - 新editorの直接起動とmonitorへの復帰。旧shellのeditは引き続き旧editorを起動すること。
6. 新asm/bin再生成一致、配置・サイズ・保存本文の完全一致と、旧サンプルの開始時ハッシュ保持を確認する。
7. HANDOFFのDay 45回帰セット・VM自己テスト・既存cmpを実行し、件数と旧動作を維持する。成功後だけREADME/manual/ROADMAPへ実測を記録する。

すべてのファイル操作テストは一時ディレクトリ内で行い、普段の作業ファイルを上書きしない。
最低回帰セットは次の通り。新テストの件数は実装後に実測し、現段階では予告しない。

```sh
make test-shell-editor-parts all
make test-shell-editor
make test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage test-line-copy test-line-editor test-command-split test-command-arguments test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string all test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

## 未決事項と後段へ回す事項

最小仕様の未決事項はなし。上表の11項目、番号・レジスタ・配置・入力不正の扱いを承認済み。

Jの親子引数転送、複数行、仮想ディスク・自作FS、常駐OS、画面編集、引用符の解釈、複数引数、
名前一覧表示、削除・rename、自動保存/自動読み込み、終了確認、並行実行、公開・コミット・記事原稿は対象外。

## 部品入口と検証対応（2026-11-24確定）

notes/named-line-storage.hにsave_named_line(memory, memory_size, body_address, name_address)と
load_named_line(memory, memory_size, body_address, name_address)を置く。成功0・失敗1。
名前32 byteをhostへ確保して文法検証後、保存時は本文64 byteも検証してからopenする。
notes/046-named-line-storage-test.cは最初はこの部品だけ、通過後に-DNAMED_STORAGE_VM_TESTでVM経由も実行する。
stdioをテスト内で置換し、open回数、open成功数とclose回数、部分write・read/close失敗を検査する。
VM経由ではfetch用命令を一時配置し、fetch後に元byteへ戻してからexecuteすることで、全メモリの期待値と独立に照合する。
名前の正規化は新asm内のprepare_nameで行う。入力R6=引数先頭、戻りR0=0（使用可）/1（入力不正）、R1=名前領域先頭。
R0〜R7・フラグを作業用とし、名前なしは名前領域の先頭NULで区別する。hostの名前付き部品は空名を拒否し、名前なしは既存4/5へ振り分ける。

## 実装・検証結果（2026-11-24）

部品単体152ケースを通過後にVMへ統合し、同じ152ケースをfetch/decode/execute経由でも確認した。
別途、部品のみのテスト内でメモリ容量0〜63 byteに対する128呼び出しを検査した（152件の内数ではない）。
新named-editorの入出力157ケースが通過。2ファイルの選択保存・復元、line.txt既定操作、名前・本文・入力上限、NUL、失敗時保持、monitor復帰、1000回の操作反復を確認。
296命令1184 byte + 16文字列366 byte = 1550 byte。末尾の次0x60E<=0x800、名前/入力/編集/状態領域と非重複。
asmからの再生成binとの全byte一致、ファイル本文一致、旧サンプルと旧テストの開始時SHA-256保持を確認した。
Day 45回帰セット、VM自己テスト、既存cmpは実装時の確認記録。別ビルドVMとMakefileの通常入口は、条件付き合格後の最終状態で2026-11-24に再実行して通過した（wp/codex-day46-conditional-evidence.jsonの実行[4][5]、生ログwp/codex-day46-conditional-log-05.txt）。
最初のビルドはhelp文字列のソース1行がassemblerの上限を超えたため失敗した。表示を変えず2文字列へ分け、assemblerの仕様は変更していない。
初回の入出力実行[8]は144ケース通過後に失敗した。前報告でテスト入力の誤りとした扱いと、その後に追記した仕様の限定は、監査で未承認と指摘された。
2026-11-24の監査修正では、入力段落を開始記録の本文に戻し、60空白＋save aをSave failed.としてファイルを変更せずに扱う実装へ修正した。
修正後の最終asm/binに対し、部品152・VM152・入出力157ケースを再実行し、すべて終了コード0。コマンドと全文はwp/codex-day46-audit-evidence.json、生ログwp/codex-day46-audit-log-02.txt。
開始基準はwp/codex-day46-start.json、生ログはwp/codex-day46-log-01.txt以降、コマンド・終了コード・全文はwp/codex-day46-evidence.json。
[解説](../test-code-explanations/046-named-line-storage.md)も参照。記事原稿・公開・コミット、段階Jの実装は行っていない。

条件付き合格後、I/Oの独立ケースを59空白・65 byteへ変更し、ループ内の60空白・66 byteと区別した。定義展開による重複照合では157件すべてが異なり、最終対象テストも部品152・VM152・I/O157件、終了コード0（wp/codex-day46-conditional-log-02.txt / 03.txt）。
