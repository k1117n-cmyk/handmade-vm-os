# Day 49: 複数行を名前付きファイルへ保存・復元する（段階K・後半）

## 状態・対象・完了条件

2026-12-02、仕様案の監査合格後、ユーザーが推奨12項目とDay 49の番号を承認した。
512 byte固定、全体入力異常のEdit failed.、既存.gitignore維持、K1を保持した別サンプルを採用する。
部品→VM統合→変換部品→新サンプル→入出力/回帰確認の順に実装する。

K1は[Day 48](048-multiline-editor.md)のメモリ内編集まで完了し、監査合格・8d0c7c0へコミット済み。
K2の成功条件は、最大8行・各本文63 byteの行列を名前付きhostファイルへ保存し、
再起動後の明示loadで同じ行数・各行のbyte列・空行を復元できること。
不正ファイルやI/O失敗では現在の編集内容を保持することも成功条件に含む。
到達点はKの複数行保存・復元までで、仮想ディスク/自作FSやOSサービスの実装とは区別する。

## 基準と保持する約束

[機械状態](000-machine-state.md)、[名前付き1行保存](046-named-line-storage.md)、
[名前転送](047-editor-name-transfer.md)、[複数行編集K1](048-multiline-editor.md)を基準にする。
現在地は[ROADMAP](../../ROADMAP.md#current-status)、再開手順は[HANDOFF](../HANDOFF.md)。

- 1 MiBメモリ、R0〜R7、PC=0、SP=0x100000、zero flag=false、既存ISA/assembler構文を保持。
- 既存shell/editor/named-editor/argument-shell/argument-editor/multiline-editorと、そのasm/bin/テストを保持。
- SYSCALL 4/5/9/10は本文0〜63 byte・NUL/CR/LFなしの既存規約を保持する。
  6/8/11の起動先・親子規約と11の0xB00引数/ロード上限、未実装7を変更しない。
- K1の8×64 byteスロット・0〜8行・1行0〜63 byte・表示/挿入/置換/削除と入力127 byteを継承する。
- K2ではhostはbyte転送、VM上のeditorは行とファイル形式の変換・検証を担当する。

## 承認済み12項目（2026-12-02）

| # | 項目 | 採用仕様 | 比較案・理由 |
|---|---|---|---|
| 1 | 新サンプル・起動 | programs/stored-multiline-editor.asm/.binを別途追加。直接/monitor起動のみ。起動時0行、自動load/saveなし | K1のbyteと比較用動作を保持。shell接続・起動名転送は本段階へ追加せず、旧editの起動先を維持 |
| 2 | 行容量 | K1と同じ8行×64 byte、各本文0〜63 byte、本文合計最大504 byte | 容量増大や可変長配列を同時に導入しない |
| 3 | ファイル形式 | 各行を本文＋LFで連結。0行は0 byte。最大8×64=512 byte。NUL終端・行番号・ヘッダを保存しない | 行スロットの丸ごと保存よりhost上で内容を確認しやすく、末尾の空行も区別できる |
| 4 | loadの厳格さ | 非空ファイルは最終LF必須。CR/NUL、9行以上、行長64 byte以上を全体拒否。UTF-8検査はしない | LFなし最終行やCRLFを受理する案は変換規則が増える。まずsaveで書いた形式を厳密に復元 |
| 5 | 名前 | save [name] / load [name]。省略時はlines.txt、明示名はその操作だけ。046と同じ1〜31 byteの文法 | line.txtを既定名にする案より、既存1行サンプルのファイルと分離できる。起動名/最後の操作名は保持しない |
| 6 | 転送入口 | 新SYSCALL 12=名前付きbyte保存、13=名前付きbyte読み込み。1回最大512 byte、行形式を解釈しない | 9/10の拡張は旧規約を変える。hostが行スロットを直接解釈する案よりVM/hostの責務を分けられる |
| 7 | ABI | R0=転送領域、R1=名前32 byte領域、R2=save時byte数/load時容量。戻りR0=0/1、load成功時だけR2=実長 | NUL終端では空行/LFや512 byteちょうどを扱いにくい。別の長さ出力ポインタは増やさない |
| 8 | 範囲/重複 | 0〜512 byteを受け付け、減算で範囲検査。0 byteでは末尾の次のアドレスを許可。名前と本文の重複は許し、hostへ名前を先にコピー | 重複を禁止するより既存の名前コピー方式に沿う。0 byte時にも不正な巨大アドレスは拒否 |
| 9 | loadの保持 | hostで全read/末尾確認/close成功後に転送領域へ反映。VMでは別領域へ全行を復号・検証後だけ行数/512 byte本文を置換 | 1行ずつ本体へ反映すると後半の不正/失敗で元の文書を失う |
| 10 | save失敗 | 検証後にwbで直接上書き。短いwrite/close失敗は1。編集内容は保持するが旧ファイル保持は保証しない | 一時ファイル＋置換/同期書込みは保存方式を別に設計する必要がある |
| 11 | 入力・通知 | K1の127 byte/NUL/CR/LF/EOFを継承。正常入力の保存/読込結果はSaved./Loaded./Save failed./Load failed. | 全体超過/NULはK1同様、コマンド識別前にEdit failed.。切り詰めた名前で操作しない |
| 12 | 配置/スタック | コード/定数末尾<=0x2000、K1領域を継承し、名前0x2300、転送0x2400、復号行列0x2600、仮行数0x2800。CALLI最大3段/12 byte | 11の起動名領域や旧bin配置を変更しない。正確な命令数/サイズは実装後に測る |

## ファイル形式と境界

LFの値は0x0A。ファイルには表示用の「1: 」等を含めない。
本文はNUL/CR/LF以外のbyteをそのまま保存する。タブ・引用符・バックスラッシュ・非ASCIIも保持し、
長さは文字数ではなくbyte数で数える。保存時にUTF-8を分割したり変換したりしない。

| ファイルのbyte列（\nはLFの表記） | 復元する行列 |
|---|---|
| 空（0 byte） | 0行 |
| \n | 空行1つ |
| abc\n | abcの1行 |
| abc\n\n | abcと空行の2行 |
| \n\n | 空行2つ |
| 各63 byte＋LFを8組 | 8行、ちょうど512 byte |

LFは1行を確定し、最終LFの後に暗黙の空行を追加しない。
「末尾に空行を1つ保持した文書」は、その空行自身のLFが必要。
たとえばabc\nは1行、abc\n\nは2行である。

非空なのに最後がLFでないファイル、CRLF、途中CR、NUL、行長超過、行数超過はLoad failed.。
先頭/途中/末尾の空白だけの行は有効で、空行とはbyte列で区別する。
新saveの正規形式は既存1行サービスの形式とは異なる。旧9/10等のLF拒否はそのままで、
旧ファイルabc（最終LFなし）を新editorが自動変換して読むことはしない。
旧line.txtも明示名として指定できるが、既定はlines.txtとし、名前なし操作では混ぜない。

## SYSCALL 12/13のABI

命令byteは12が60 00 00 0C、13が60 00 00 0D。実装・検証は末尾に記録する。
12/13はこの承認で採用し、未実装7を再利用しない。

| 項目 | 12: save | 13: load |
|---|---|---|
| R0入力 | 転送元アドレス | 転送先アドレス |
| R1入力 | 名前用32 byte領域のアドレス | 同左 |
| R2入力 | byte数L（0〜512） | 容量C（0〜512） |
| 成功 | R0=0。R2はLのまま | R0=0、R2=読み込んだ実長0〜C |
| 失敗 | R0=1。R2を保持 | R0=1。R2を入力容量Cのまま保持 |
| VMメモリ | 成否とも全て保持 | 失敗時は全て保持。成功時は実長byteだけを書き、残りC-実長byteを保持 |

両入口ともR1/R3〜R7、SP、zero flag、running、is_childを保持し、fetch後のPCから続ける。
syscall自身は通知/診断を出さず、0/1で返す。既存の入出力サービス同様、子VMからも利用できる。
レジスタのR0/R2はメモリ中の同名領域とは別であり、load先と名前領域が重なれば、
load成功後に名前のbyteが置換されることは許される。

範囲検査と名前:

1. R2<=512を検査する。転送範囲はR0<=memory_sizeかつR2<=memory_size-R0で検査し、加算しない。
   VMではmemory_size=0x100000。R0=0は有効。R0=0x100000はR2=0のときだけ有効。
   R0>memory_size（UINT32_MAXを含む）は0 byteでも拒否。0 byteでは転送先/元を参照しない。
2. R1にはメモリ内の32 byte全体を要求し、32 byte以内に終端0がある非空名だけを許可する。
   先頭ASCII英数字、以後ASCII英数字/./_/-、1〜31 byte。名前中の空白は除去せず拒否する。
   パス、引用符、タブ、非ASCII、空名、32 byte名、終端不足は失敗。
3. 検証後、名前をhostの32 byte一時領域へコピーする。saveは本文もhostの512 byte一時領域へコピーし、
   全検証とコピーが成功してからだけファイルを開く。名前と転送元/先の重複は許可する。
   不正な呼び出しはファイルを開かず、既存のファイル/全VMメモリを保持する。

hostはbyte列のNUL/CR/LF・行数・行長を解釈しない。0や任意byteも転送するサービスである。
名前はhost作業ディレクトリ直下、通常のfopen相当。大文字小文字の扱いとsymlinkはhostに従う。
専用ディレクトリ・パス指定・隔離機構を追加しない。

## host部品の実装規約（2026-12-02）

notes/named-byte-storage.hに固定長一時領域を使うsave_named_bytes(memory, size, body, name, length)と
load_named_bytes(memory, size, body, name, capacity, actual)を定義する。
戻りuint32_tは0/1。actualはhost側uint32_t出力先で、成功時だけ実長へ更新し、失敗時は保持する。
actualはVMメモリと重ならない有効なhost変数を呼び出し側が渡す。VM統合ではローカル変数を使う。
両関数の転送上限は512、名前検証は既存named_line_nameを再利用し旧部品は変更しない。
saveはVMメモリを変更せず、loadはread/probe/close成功後だけ実長を反映する。
範囲はsize_tのsizeに対して減算で検査し、0 byteではbody==sizeまで許可する。

## host側のI/Oと失敗

saveは検証済み名前をwbで開き、write長がLと一致し、ferrorなし・close成功なら0。
L=0もファイルを開いて0 byteへ切り詰める。write不足・writeエラー・close失敗はいずれも1。
open失敗後はcloseせず、open成功後は成否によらず1回だけcloseする。
書き込み開始後の失敗では、旧内容や新内容の完全性を保証しない。自動再試行・atomic replace・fsyncは行わない。

loadはrbで開き、容量Cまでhost一時領域へ読み、容量ちょうどなら次の1 byteでEOFを確認する。
容量未満ならEOF到達が必要で、read/EOF確認/closeのすべてが成功したときだけ反映する。
C=0も1 byteの末尾確認を行い、空ファイルだけ成功する。容量を1 byteでも超えるファイルは失敗。
エラー経路もopen成功後は1回だけcloseし、read/probe/closeの失敗では全VMメモリと入力R2を保持する。
成功時は実長だけコピーし、NUL終端や残り領域の0埋めは追加しない。0 byte成功ならメモリを一切書かない。

## VM上のeditorの変換と保持

saveは現在の行数/スロットから、各本文とLFを転送領域へ連結する。8行×63 byteでも512 byteに収まる。
長さをR2へ入れ、名前をR1へ、転送元をR0へ指定して12を呼ぶ。
転送領域の末尾にNULを置く前提は持たない。saveの成否で本文512 byteと行数を変えない。

loadはR0=0x2400、R1=名前、R2=512で13を呼ぶ。
失敗ならLoad failed.を出し、本文512 byteと行数を保持する。
成功でもすぐに本文を変えず、R2の実長だけを読んで別の512 byte領域へ行列を復号する。
復号先を0埋めし、LFごとに1行確定、各行63 byte以下・8行以下・最終LF・NUL/CRなしを全検査する。
0 byteは0行として有効で、load成功後に現在の行列を全て空へ戻す。

全体検証後だけ、復号した512 byteと仮行数を本体へコピーしてLoaded.を表示する。
不正ファイルではLoad failed.、本体/行数は全保持。名前作業/転送/復号領域が変更されることは許す。
この「editorの本文保持」と「13がI/O失敗時に全メモリ保持」は異なる層の規約として検査する。
実長より後ろの古い転送byteを参照して復号しない。

## コマンドと入力

K1のMultiline>、help/show/insert/replace/delete/quit、Goodbye from multiline editorとLFを継承する。
空文書・空行・表示の番号・番号後の本文空白の規則も変えない。save/loadだけを追加する。

| 入力 | 動作 |
|---|---|
| save / load、または引数が半角空白だけ | lines.txtを操作 |
| save memo.txt / load memo.txt | その操作だけmemo.txtを使う |
| save memo.txtの後にsave | lines.txtを使う。memo.txtを既定名へ変更しない |
| save a b / load ../memo.txt / save "memo.txt" | 名前不正。Save failed. / Load failed.とLF。ファイルを開かない |
| 入力全体127 byte超過またはNUL | K1と同じEdit failed.とLF。コマンド識別前に拒否し、LFまで消費する |
| 途中EOF | 既存input EOFで即停止。未完の行を実行せず、ファイル操作しない |

先頭/区切り/名前末尾の半角空白を除き、残り全体を1つの名前として検査する。
空なら既定名lines.txt、内部空白/タブ等は拒否する。syscall側では空白を除去しない。
saveX、loadX、saveと名前のタブ区切りは未知のコマンドとしてUnknown command。
認識できたsave/loadの名前不正とI/O/形式不正は各操作の失敗通知を出す。
全体超過/NULではSave failed./Load failed.へ振り分けるための入力トークン追跡を追加しない。
LFで確定した操作の失敗ではeditorは続行する。途中EOFは上記のとおり停止する。
quit/EOFの自動保存や確認質問は行わない。

helpはK1の全文のquit行の直前へ、次の2行を挿入する（各行末LF）:

```text
save [name]: write lines (default: lines.txt)
load [name]: read lines (default: lines.txt)
```

通知は成功がSaved. / Loaded.、失敗がSave failed. / Load failed.（いずれもLF）。
既存K1の入力・容量・不正番号に対するEdit failed.、未知コマンドのUnknown commandも保持する。

## 配置・生成物の約束

以下は新stored-multiline-editorだけの配置。既存K1のファイルや領域の約束を変更しない。

| 領域 | 両端を含むbyte範囲 | 用途 |
|---|---|---|
| 命令・定数 | 0x0000〜0x1FFF以内 | 末尾の次<=0x2000 |
| 入力/作業行 | 0x2000〜0x207F / 0x2080〜0x20BF | K1と同じ128 / 64 byte |
| 本体行数/入力フラグ | 0x20C0 / 0x20C1 / 0x20C2 | K1と同じ |
| 予約 | 0x20C3〜0x20FF | 使用しない |
| 本体行列 | 0x2100〜0x22FF | 512 byte |
| 名前 | 0x2300〜0x231F | 32 byte。毎操作で正規化した名前/既定名を書き、名前を記憶しない |
| 予約 | 0x2320〜0x23FF | 使用しない |
| 転送byte列 | 0x2400〜0x25FF | 最大512 byte、NUL終端不要 |
| 復号行列 | 0x2600〜0x27FF | 仮の512 byteスロット |
| 仮行数 | 0x2800 | 復号が成功した行数0〜8 |
| スタック | SP=0x100000から下向き | 最大CALLI3段の戻り先12 byte（0xFFFF4〜0xFFFFF） |

通常quit後はSP=0x100000。EOFはループ直下のread_line内で停止しSP=0xFFFFC。
命令数・文字列数・binサイズ・テスト件数の実測は末尾の検証結果を参照。
新binの再アセンブル全byte一致と、領域/スタックの非重複を確認する。
既存K1の2175 byteや他のbinと新binの全体一致を約束するものではない。

## 操作例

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

保存byte列はalpha\n\nの7 byte。最後のshowは「1: alpha」と「2: 」を各LF付きで表示する。
再起動直後は0行で、明示load memo.txt後だけ同じ2行を復元する。
load失敗時はtemporaryの1行を保持し、途中までの行列を表示しない。

## VM変換部品の実装規約（2026-12-02）

| 部品 | 入力/結果 | 保持/変更 |
|---|---|---|
| encode_lines | K1不変条件を満たす本体行列から転送領域へ直列化。R2=実長、R0=0 | 全レジスタとzero flagはscratch。全本体/行数/入力/名前を保持。転送の実長byteだけ変更 |
| decode_lines | R2=実長（0〜512）。R0=0/1。成功時だけ復号行列と仮行数が有効 | R2保持、他レジスタとzero flagはscratch。本体/行数/転送/入力/名前を保持。失敗時も仮行数保持、復号領域は変更可 |
| commit_lines | 検証済み復号行列/仮行数を本体へコピー。R0=0 | R0/R1/R2/R5とzero flagを変更、R3/R4/R6/R7保持。本体512 byteと行数だけ変更 |
| prepare_storage_name | R6=入力中の終端0付き引数。R0=0/1、名前領域へ正規化 | 全レジスタとzero flagはscratch。入力/本体/行数/転送/復号/仮行数は保持。名前作業領域は失敗時変更可 |
| storage_name_character | R0=文字、R5=位置。R7=0/1 | R3/R4/R7とzero flag変更、R0/R1/R2/R5/R6保持 |

名前準備は入力バッファ内のLF確定済み・超過/NULなしの文字列を受ける。
encode/decode/commitはleaf、名前準備から文字検査を呼ぶ。最大CALLI3段/12 byte以内を実行中のSPで検査する。
上記規約の保存版はwp/codex-049-codec-spec-before-code.md。部品のasmは新サンプル内のマーカー間を抽出して検証する。

## 実装・検証順序

1. 2026-12-02承認済みの12項目とDay番号に従う。
2. 仕様に部品ごとの引数/戻り値/変更・保持レジスタ/メモリ/スタック規約を記し、その保存版を残す。
3. hostの名前付きbyte転送部品を小さく検証する。既存named-line-storage.hの名前文法は継承し、旧9/10を改変しない。
   0/1/511/512/513 byte、容量未満/ちょうど/超過、容量0と空/非空、NUL/CR/LFを含む任意byte、
   名前1/31/32 byte・空・終端不足・文字種、アドレス0/末尾/末尾の次/UINT32_MAX・重複、
   open/read/write/probe/closeの故障、検証失敗時にopenしないこと、失敗時全VMメモリ保持を検査する。
4. 部品通過後にVMの12/13へ統合し、同じケースをVM経由でも確認する。
   R0/R2の結果とR1/R3〜R7・SP/フラグ・状態の保持、子からの利用、成功時の転送領域外保持を確認する。
5. VM上の直列化/復号・名前準備を小さいプログラムで検証する。
   0/1/7/8/9行、本文0/1/62/63/64 byte、空行と最終空行、0/511/512/513 byte、
   最終LFなし/CRLF/NUL、転送末尾の古いbyte無視、失敗時の本体/行数保持、境界目印と規定レジスタを直接照合する。
6. 確認済み部品を新サンプルへ統合してbin生成し、全stdout/空stderr/終了コード/保存ファイル全byteを独立期待値で検証する。
   K1の行編集ベクトルは新サンプルでも保持し、名前なし/明示名/別名後の既定名/長い名前と入力、
   保存・再起動・明示load・最終空行、欠落/不正ファイル/各失敗後の編集継続、quit/EOF非保存、monitor再起動を加える。
   テストでは一時作業ディレクトリを使い、指定ファイル以外の集合/内容保持を確認する。
7. 全byte再アセンブル一致、サイズ/命令/文字列の実測、別ビルドVM/assembler、Makefileの通常入口を確認。
   K1部品226・I/O282とHANDOFFのDay 48完了記録が参照するDay 47回帰セット全体・自己テスト・既存cmp・047-smokeを最低回帰とする。
8. 仕様/解説・programs/README・トップREADME/manual索引・ROADMAP/HANDOFF/WORKLOGを役割別に更新して監査へ回す。
   記事作成・公開・コミット、次の段階はユーザーの指示に従う。

実装対象はnotes/named-byte-storage.h、notes/049-multiline-storage-test.c、notes/vm.cの入口追加、
notes/049-multiline-codec-test.c、新stored-multiline-editor.asm/.bin、
tools/test-multiline-codecs.py、tools/test-multiline-storage.pyとMakefile。

## 確定事項と対象外

上表の12項目とDay 49番号は2026-12-02承認済み。
K1の規約を変える必要や、ここにない外部仕様の判断が実装時に生じたら、追加判断を求める。

起動名の転送とshellへの接続は、K2成功条件に必要なファイル復元と分け、本段階では対象外。
必要なら新起動先/配置/ABIを別途設計する。SYSCALL 11に新binを差し替えない。
仮想ディスク・自作FS、常駐OS、raw mode/画面制御、行内部分編集、undo、容量増大、
複数引数/引用符の解釈、旧形式/CRLFの自動変換、自動保存/起動時load、atomic replaceは対象外。

## 実装・検証結果（2026-12-02）

host部品136ケースを先行確認し、VM統合後に同じ136ケースを部品/VM経由で確認した。
直列化/復号/名前準備/文字検査の569ケースを先行確認し、新サンプルへ統合後も同じ569件が通過。
入出力はK1から引き継いだ280件＋保存関連97件＝377件。K1のsave/loadを未知とする2件は、
新サンプルでは有効コマンドのため保存関連ケースで置き換えた。既存K1自体の226/282件は保持して回帰で全実行した。

新I/Oのうちmonitor2件を除く375件を通常VMと計測ハーネスの両方で実行し、
stdout全文・stderr・終了コード・保存ファイル全byte・本体行数/512 byte・目印/予約領域・SPを照合。
0行と空行、末尾の空行、最大512 byte、形式不正/過大ファイル、既定名/明示名、
失敗後の編集継続、古い転送末尾の無視、100回の大小load反復、再起動後の明示復元を確認した。

| 生成物 | 命令数 | 命令byte | 文字列数 | 文字列byte | 合計byte | 末尾の次 |
|---|---:|---:|---:|---:|---:|---|
| stored-multiline-editor.bin | 711 | 2844 | 20 | 479 | 3323 | 0xCFB<=0x2000 |

再アセンブル全byte一致、別ビルドVM/assembler、monitor復帰/再起動、Makefile通常入口を確認。
既存回帰・自己テスト・既存cmp・047-smokeも通過した。
047-smokeの一時環境へ新依存named-byte-storage.hをコピーする1項目だけを追加し、旧期待値は保持した。
旧サンプル/テスト/bin/assembler/.gitignoreは保持。L以降・記事・公開・コミットは未実施で、K2の監査結果を待つ。

開始基準wp/codex-049-start.json。承認仕様控えwp/codex-049-approved-spec-before-code.md、
変換規約控えwp/codex-049-codec-spec-before-code.md、統合前の部品実体wp/codex-049-codecs-tested.asm。
コマンド/終了コードwp/codex-049-evidence.json、生ログwp/codex-049-log-01.txt以降。
部品先行03、VM04、変換先行06、生成07、変換/新I/O08、別ビルド09、既存回帰10、
自己テスト11、既存cmp12、047-smoke13。[解説](../test-code-explanations/049-multiline-storage.md)も参照。
