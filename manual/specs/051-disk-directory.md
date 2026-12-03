# Day 51: 媒体形式・初期化・ディレクトリ一覧（段階L2）

## 状態・対象・完了条件

2026-12-02の仕様。共通仕様はDay 50に従う。段階固有の詳細は「L2詳細規約」に示す。D1のhelp追加、D2の部品流用方針、D3の毎回の読込・全検査、D4の初期化手順、D5の通知区別、D6のメモリ配置、D7の最大3段・12 byte、D8の部品・統合・回帰検証を規約とする。
初期化、header/directoryの全体検査、項目番号順の名前・実長一覧までを扱う。保存・削除はDay 52へ分ける。

## 基準と保持する約束

[機械状態](000-machine-state.md)、[Day 49](049-multiline-storage.md)、
[Day 50仕様のL全体設計・共通規約](050-block-storage.md)を基準にする。
既存ISA/syscall/サンプルとDay 49の規約を保持する。L共通の13仕様項目・配置・検証計画はDay 50仕様を参照する。
段階別カード: [50: L1](050-block-storage.md) / [51: L2](051-disk-directory.md) / [52: L3](052-fixed-slot-filesystem.md) / [53: L4](053-disk-multiline-editor.md)。

## L2: 媒体形式・初期化・一覧

### ブロック配置

| ブロック番号 | byte位置 | 内容 |
|---|---|---|
| 0 | 0〜511 | header |
| 1 | 512〜1023 | directory（64 byte×8項目） |
| 2〜9 | 1024〜5119 | 項目iのdataはblock 2+i（i=0〜7） |
| 10〜15 | 5120〜8191 | 将来予約。通常のFS操作では使用せず、format時だけ0にする |

headerはbyte 0〜3がASCII HVFS、4がversion=1、5がblock size符号=9（2の9乗=512）、
6がblock数16、7が項目数8。8〜511は0。mountはこの512 byte全体を既定値と照合する。
headerにhostパス・ファイル名・VMアドレスは保存しない。

### directoryの1項目（相対offset）

| offset | byte数 | 内容 |
|---|---:|---|
| 0 | 1 | 使用状態。0=空き、1=使用中。それ以外は不正 |
| 1〜32 | 32 | 名前。使用中は1〜31 byte＋NUL、終端後はすべて0 |
| 33〜34 | 2 | 実長0〜512。big-endian、上位byte×256＋下位byte |
| 35〜63 | 29 | 0固定 |

空き項目は64 byte全体が0。使用中は046の名前文法に合い、長さ<=512、名前後/予約byteは0。
使用中の名前はASCII byte列の完全一致で比較し、大文字小文字を区別する。重複名が1組でもあれば全directoryを拒否する。
mountはheaderとdirectoryの全項目を検査し、成功するまで一覧や検索結果を利用しない。
有効なheaderでも全0の未使用data、または任意の予約block内容は拒否理由にしない。
使用中dataの実長後はputが0埋めし、getはこのpaddingも検査する。mount/一覧ではdataを走査しない。
checksumはなく、実長内の任意byteの破損は検出できない。

mkfs YESは確認語YESを含む完全な明示操作だけで実行し、起動時/不正媒体/失敗時に自動実行しない。
既存ファイル全体を消す操作である。block 0を全0にして無効化、block 1〜15を全0、最後に正規headerを書く。
どれかのwriteが失敗したら中止し、成功とは通知しない。最後のwriteが部分成功した場合を含め、失敗後の媒体状態は保証しない。
実行時の確認語は破壊的操作の取り違えを防ぐ操作仕様であり、L2検証では使い捨てイメージだけに実行する。
一覧は項目番号順で名前と実長を表示し、hostのディレクトリ一覧を使わない。
fs-inspectはhelp / mkfs YES / ls / quitを持つ。固定の有効/不正fixtureから一覧と拒否を確認する。
fixtureは検証用であり、利用者のファイルをhostへ保存するFS実装の代わりにしない。

## L2詳細規約（2026-12-02）

以下はL2の詳細規約。D1〜D8を下記の規約とする。媒体形式・共通13項目は保持する。

| # | 項目 | 規約 | 理由・比較 |
|---|---|---|---|
| D1 | 入口・入力（規約） | 新programs/fs-inspect.asm/.binを直接/monitorから起動。help / mkfs YES / ls / quitの完全一致 | 従来の3コマンドへhelpを追加し、操作を画面で確認できる。完全一致で誤初期化を防ぐ |
| D2 | 部品ABI（規約） | fs_mount / fs_listは引数なし、R0=0成功/1読込I/O失敗/2形式不正。fs_formatは引数なし、R0=0成功/1書込失敗。下記の固定作業領域を使う | FSの成否・失敗種別と比較helperの真偽値を区別。compare_commandはL1と同じABI・命令列を流用し、入力配置依存のread_lineだけ別名fs_read_lineへ移植する。詳細は下記 |
| D3 | mount（規約） | block 0→1の順でreadし全検査。成功前には一覧を出さない。呼出しごとに再読込 | 部分的に正しいdirectoryや古いcacheを根拠にしない |
| D4 | format（規約） | 0無効化→1〜15消去→0正規headerの計17 write。初回失敗で中止し、自動再試行なし | 成功通知と失敗後の媒体保証を区別できる |
| D5 | 一覧・通知（規約・案B） | 下記のstdout全文。名前と十進実長を項目番号順に出す | I/O失敗はRead failed.、形式不正はInvalid filesystem.。原因に応じた対処と後続段階の検証を助ける。未初期化と破損は区別しない |
| D6 | メモリ（規約） | 共通FS領域0x4000〜0x47FFと、入力0x5300〜0x5381を使用 | L3の転送0x5000/名前0x5200と重ねない |
| D7 | 呼出し段数（規約） | fs_list→fs_mount→validatorの最大3段、12 byte。validatorはleaf | レジスタの退避先と最小SPを先に定め、実測で照合する |
| D8 | 検証・生成物（規約） | VM命令の部品テスト→統合I/O→再起動・回帰。ケース群は下記、件数とbinサイズは実装後に実測 | host側で同じFSを書いてその動作だけを検査する代用を避ける |

### 部品の契約と呼出し構造

fs_mount/fs_format/fs_listと2つのvalidatorはCALLI/RETで通常復帰し、SPは呼出前へ戻す。
R1〜R7とzero flagはscratch、R0は戻り値とする。コード・定数・呼出側領域は保持し、
FS作業領域と使用したstackだけを変更できる。入力・比較・表示helperの入出力は下表に従う。
失敗時もFS作業領域の旧内容は保証しない。runningは通常復帰中は継続し、PCはRETの復帰先となる。
SYSCALL 14/15自身のレジスタ保持規約とは区別する。部品にOSのメモリ保護は持たせない。

| 部品 | 入力・戻り値・副作用 | 呼出し |
|---|---|---|
| validate_header | 0x4000の512 byteを正規headerと照合。R0=0/1。媒体I/O・画面出力なし | leaf |
| validate_directory | 0x4200の512 byte全体の状態・名前・長さ・予約・重複を検査。R0=0/1。媒体I/O・画面出力なし | leaf。名前文法と重複比較は内部ループ |
| fs_mount | block 0をheaderへread、header検査後block 1をdirectoryへreadし検査。R0=0成功/1読込I/O失敗/2形式不正。write・出力なし | 上記2 validatorを順次CALLI |
| fs_format | 共通規約の17 write。全成功でR0=0、いずれか失敗でR0=1。read・出力なし | leaf。SYSCALL 15はCALLI段数に含めない |
| print_length | R0=0〜512の実長。先頭0なしの十進ASCIIを出力、0は1文字。戻り値なし、R0〜R7/flagはscratch | leaf。新しい除算命令は使わない |
| fs_list | 毎回fs_mountし、成功時だけ一覧を表示しR0=0。失敗は無出力でfs_mountのR0=1/2をそのまま返す | fs_mount / print_length |
| fs_read_line | 入力領域と超過/NULフラグを更新。R0〜R7/flagはscratch | leaf |
| compare_command | L1と同じR1=入力/R2=定数の有効なNUL終端文字列、完全一致でR0=1、不一致0。文字列保持、R0〜R7/flagはscratch | leaf。L1の命令列を流用 |

L1からの流用境界: compare_commandはprograms/block-demo.asmの同名leafと同じ命令列・ABIを
fs-inspectへ複製し、旧サンプルは変更しない。R1/R2は比較中に進むため入力レジスタの保持を期待しない。
入力部品はL1のread_lineを基に、固定アドレスだけを0x5300/0x5380/0x5381へ置き換える
L2専用fs_read_lineとする。名前を分けることで旧配置への書込契約と混同させない。
入力規則・全レジスタ/flagがscratch・leaf/EOF停止という振舞いはL1を継承する。
比較helperの真偽値（1=一致）は、FS操作の成否（0=成功）とは別の契約として呼出側で分岐する。
fs_mountはSYSCALL 14の失敗1を読込I/O失敗1として返し、validatorの不正1を形式不正2へ変換する。
最初に検出した失敗で復帰する。header不正なら2を返し、directoryは読まない。
fs_listの失敗戻りをmainで1→Read failed.、2→Invalid filesystem.へ対応させる。
validator/fs_formatの0/1は変更しない。Day 52/53の公開put/get/removeの0/1契約はこの変更の対象外とする。

validatorはheader/directory本体を保持し、必要な作業は0x4600以降へ置く。
fs_listはmount成功後にのみ名前や実長を参照し、前回mountの成功を再利用しない。
header不正ならdirectoryをreadせず終了する。directoryの後半が不正でも前半の名前を1件も出さない。
fs_mount/fs_listは媒体へwriteしない。formatの途中失敗後でも次のlsは必ず再mountする。
fs_formatは毎回0x4400〜0x45FFを全0で初期化し、無効化とblock 1〜15の消去に使う。
最後のwriteにだけ0x4000で構築した正規headerを使い、block 0へ書く。
各部品の失敗でVMを停止せず、mainへ戻す。fs_read_line中のEOF停止だけは既存SYSCALL 2を継承する。

### 作業領域とstack

| 範囲 | 用途 |
|---|---|
| 0x0000〜0x3FFF | コード・定数。末尾の次<=0x4000 |
| 0x4000〜0x41FF | header読込/format構築用512 byte |
| 0x4200〜0x43FF | directory読込512 byte |
| 0x4400〜0x45FF | formatの全0書込用512 byte。L2のmount/一覧はdataを読まない |
| 0x4600〜0x461F | validatorのindex・名前長・比較位置等（最大8個の32bit word） |
| 0x4620〜0x463F | 一覧の項目index・復帰後に必要な値（最大8 word） |
| 0x4640〜0x465F | formatのblock index・状態等（最大8 word） |
| 0x4660〜0x467F | 十進表示の値・桁等（最大8 word） |
| 0x4680〜0x47FF | 予約。L2では変更しない |
| 0x5000〜0x51FF / 0x5200〜0x521F | 共通の呼出側転送/名前領域。L2では使用・変更しない |
| 0x5300〜0x537F | 入力127 byte＋NUL |
| 0x5380 / 0x5381 | 超過/NUL検出のbyteフラグ |
| 0xFFFF4〜0xFFFFF | 最大3段のCALLI復帰アドレス |

呼出しごとのindexは毎回初期化する。validator、一覧、format、十進表示の状態を分け、
calleeのscratch破壊で呼出側のループが壊れないようにする。上記以外を退避領域として使わない。
main→fs_list→fs_mount→validatorが最大3段。通常quit後SP=0x100000、最小SP>=0xFFFF4。
入力中EOFはmain→fs_read_lineの1段が残って停止するため、停止時SP=0xFFFFCを期待する。
実装後、実際の全CALLI経路・最小SP・領域外保持を測定する。

### 操作と通知全文

起動時は `FS> `（末尾改行なし）だけを出す。起動時にmount/formatはしない。
入力は最大127 byte、CRを無視しLFで確定。超過またはNULはLFまで消費して入力全体を拒否する。
毎行フラグを初期化し、先頭/末尾空白をtrimしない。途中EOFは `input EOF`＋LFで停止し未確定行を実行しない。
help/未知/拒否/quit/EOFは媒体に触れない。mkfs YES以外のmkfs表記は未知コマンド。

| 入力/条件 | stdout（各通知末尾LF。quit以外は通知後FS>へ戻る） |
|---|---|
| mkfs YES全成功 | Formatted. |
| mkfs YESのいずれかのwrite失敗 | Format failed. |
| lsのmount失敗（block 0/1の読込I/O失敗、戻り1） | Read failed. |
| lsのmount失敗（header/directory形式不正、戻り2） | Invalid filesystem. |
| ls成功・使用中0件 | Empty. |
| ls成功・使用中あり | 各使用中項目を下記の行形式で表示。追加の見出し・件数・完了通知なし |
| 未知/空行/余分な引数/半角空白付き | Unknown command. |
| 超過/NUL | Input rejected. |
| quit | Goodbye from fs inspect（続いて既存HALTのCPU halted.） |

一覧の1行は `名前`＋半角空白1つ＋`実長の十進数`＋` bytes`＋LF。
単位は長さ1でもbytesとし、名前は検査済みASCII byte列をそのまま出す。
例えば項目0がmemo.txt・実長0、項目7がZ-1・実長512なら、順に次の2行を出す。

```text
memo.txt 0 bytes
Z-1 512 bytes
```

helpは次の4行（各末尾LF）。端末側の入力echoはパイプ実行のstdoutに含めない。

```text
help: show commands
mkfs YES: erase disk and initialize filesystem
ls: list names and lengths
quit: exit
```

正常quitでは `Goodbye from fs inspect\nCPU halted.\n`、途中EOFでは `input EOF\n` まで。
通常VMとmonitorの既存ロード/停止通知は変更せず、その入口ごとの全stdoutを照合する。
失敗後も入力を続ける。format成功直後のlsも省略せずblock 0/1を再readする。

読者の基本確認はリポジトリ直下のdisk.imgと画面通知で完結する。
媒体の作成は既存作成ツールを新規パスにだけ使い、fs-inspect起動後、初期化してよい媒体に対してだけ
mkfs YES→ls（Empty.）→quit→再起動→ls（Empty.）を確認する。
既存disk.imgは自動削除・自動formatせず、必要なデータがある場合はこの初期化操作を行わない。
実行手順の正本は[programs/README.md](../../programs/README.md#day-51-媒体の初期化と一覧)に記載する。
固定fixtureの有効一覧/不正拒否は自動検証で確認し、読者へ一時ファイルの手動解析を要求しない。

### D5の通知区別と設計理由（案Bの規約）

I/O失敗はRead failed.、形式不正はInvalid filesystem.と通知する。
媒体を読めない問題と、読めたheader/directoryが規約を満たさない問題を分け、原因に応じた対処を選びやすくする。
L1が読込失敗と固定パターンの不一致を分けたのと同様、転送と内容の検査を区別する。
後続段階でも原因別の部品検証に使えるが、Day 52/53の操作APIや画面文言を自動で変更するものではない。

作成直後の全0媒体はInvalid filesystem.となる。未初期化と破損はこの通知では区別できない。
欠落・サイズ違い・SYSCALL 14のopen/seek/read/close等の失敗はRead failed.となる。
形式不正とI/O失敗をともにMount failed.とする案Aは成否契約を単純にできるが、
画面での切り分けができないため用いない。失敗時の自動再試行・自動formatはいずれも行わない。
利用者が初期化してよい媒体と判断した場合だけmkfs YESを使う。

### 検証計画と実測の区別

新テストは、fs-inspectに組み込むものと同一のVM命令列を抽出して実行する。
fixture生成と期待byte列の計算はhost側で行ってよいが、検査・初期化・一覧の動作主体はVMとする。
部品名とケース名を一意に記録し、後から件数を実装と照合できるようにする。

- header: 正規値、magic4 byteそれぞれ/version/block size符号/block数/項目数の不正、予約領域の先頭/末尾および各byteの非0を検査。
- directory: 状態0/1/2/255、空き項目の各byteの非0、使用中の名前長0/1/31/32・NULなし、先頭/後続の許可文字と禁止文字、NUL後の非0、予約29 byteの各非0を検査。先頭はASCII英数字、後続は英数字・`.`・`_`・`-`だけを許可する。
- 実長: 0/1/255/256/511/512を許可、513/65535を拒否。十進表示は0〜512の全値を独立の文字列期待値と照合する。
- 全体: 同名重複を離れた項目でも拒否、大小文字だけ異なる名前を許可。空/1件/8件、空きの穴、項目番号順、先頭正常かつ末尾不正で無出力を確認。
- mount: block 0/1のread失敗をそれぞれ注入し、fs_mount/fs_listの戻り1とmainのRead failed.を確認。header不正時は戻り2でblock 1を読まない。directory不正も戻り2、mainの通知はInvalid filesystem.。全0は形式不正2、欠落/8191/8193 byte媒体はI/O失敗1。データ/予約blockは任意byteでも一覧成功し、mountが読まないことを確認。
- format: 非0の8192 byte fixtureから全byteを独立の正規イメージと比較。write要求列は0,1,…,15,0の17回。17箇所すべてへ失敗を注入し、それ以降のwriteなし・失敗戻り・成功通知なしを確認。close等のhost境界故障は050の回帰で確認する。
- 継続: ls失敗後の正規媒体再読込、成功後の媒体破損の再検査、format途中失敗後のls再検査。失敗後の媒体旧内容保持は期待しない。
- 部品流用: compare_commandのR1/R2入力・R0一致1/不一致0と文字列保持をL1規約に照合。fs_read_lineは新入力領域だけを書き、旧0x5200〜0x5281を保持することを確認。
- 入力: helpは4行の表示を期待し、媒体I/Oなし。全コマンド、誤ったYES/余分な空白/引数、空行、CRLF、127/128 byte、NUL、LFまで読み捨てた後の次コマンド、途中EOF。無関係コマンドでI/Oなし。
- 統合: 空一覧と既知の複数項目fixture、不正fixture、初期化後の別VM再起動、直接/monitorの全stdout/stderr/終了コード、全媒体byte、最小SP・領域外保持を確認。実テストは使い捨て媒体にだけformatする。
- 生成物: fs-inspect.binの命令数・定数内訳・総byte数を実測。末尾の次<=0x4000、領域非重複、再アセンブル全byte一致、別ビルドVM/assemblerとMakefile通常入口を確認する。
- 回帰: Day 50共通検証計画の既存セット・自己テスト・cmp・047/049-smokeに、050のhost/VM/作成部品/guest/I/Oを加える。新しい期待値に合わせて旧ケースを変更しない。

## 実測結果（2026-12-03）

D1のhelp追加、D2の比較部品流用と入力部品の別名移植、D3の毎回の読込・全検査、D4の初期化手順、D5の案B、D6のメモリ配置、D7の最大3段・12 byte、D8の部品・統合・回帰検証は規約とする。
案Bに伴うfs_mount/fs_listの戻り値0/1/2とmainの通知対応は上記に具体化した。
D1〜D8に仕様上の未決事項はない。媒体形式・共通13項目は保持する。
VM部品2,223ケース、統合I/O77ケース通過。既存回帰・自己テスト・047/049独立ビルド確認も通過した。
fs-inspect.binは1,667命令6,668 byte＋17文字列401 byte＝7,069 byte。
末尾の次は0x1B9D<=0x4000。通常/別ビルドassemblerで再アセンブル全byte一致。
全CALLI経路はmain→fs_read_line/compare_command/fs_format/fs_list、
fs_list→fs_mount/print_length、fs_mount→validate_header/validate_directory。
最大3段・12 byte、最小SP=0xFFFF4、quit後SP=0x100000、入力EOF後SP=0xFFFFC。
領域外・予約領域・旧入力領域保持と、媒体全8,192 byte・I/O要求順を照合した。
初期化は隔離した使い捨て媒体で確認し、既存のリポジトリ直下disk.imgは読取のみで保持した。
検証の構成と件数の内訳は[テスト解説](../test-code-explanations/051-disk-directory.md)を参照。

## 記事との対応・対象外

第31回への仮配分。記事の目的・実演・後続へ分ける内容は`articles/ROADMAP.md` のL記事配分節を参照する。
L全体の対象外はDay 50仕様に従い、常駐OS・shell接続・画面編集を追加しない。
