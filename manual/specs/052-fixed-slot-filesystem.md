# Day 52: 名前付きファイルの保存・読み込み・削除（段階L3）

## 状態・対象・完了条件

2026-12-03の仕様。共通仕様はDay 50に従う。段階固有の詳細は下記に示す。D1〜D8を規約とする。
VM側で名前を検索し、新規保存・上書き・読み込み・削除・空き項目再利用を行い、再起動後も復元できることを完了条件とする。

## 基準と保持する約束

[機械状態](000-machine-state.md)、[Day 49](049-multiline-storage.md)、
[Day 50仕様のL全体設計・共通規約](050-block-storage.md)を基準にする。
既存ISA/syscall/サンプルとDay 49の規約を保持する。L共通の13仕様項目・配置・検証計画はDay 50仕様を参照する。
段階別カード: [50: L1](050-block-storage.md) / [51: L2](051-disk-directory.md) / [52: L3](052-fixed-slot-filesystem.md) / [53: L4](053-disk-multiline-editor.md)。

## L3: VM側ファイルサービス

各操作でheaderとdirectoryを読み直して全検査する。前回のcacheを次の操作の根拠にしない。
入力名はメモリ内の32 byte領域、046と同じ文法。名前なし操作をFS部品に持たせない。
put/getは任意byteを扱い、LF・NUL・CRや文字コードを解釈しない。

| 操作 | 入力/結果 | 保存先と順序 |
|---|---|---|
| put | 名前と0〜512 byte。成功0/失敗1 | 同名なら同じ項目、未存在なら最小番号の空き。全512 byteを本文＋0 paddingで書いた後、directory block全体を書く |
| get | 名前と容量0〜512。成功時だけ実長を返す | 検索・容量検査→data全512 byte read→padding検査→実長だけ呼出側へ反映 |
| remove | 名前。未存在は失敗 | 該当directory項目64 byteを0にしblock 1を書く。dataは消去せず、次のputで全512 byte上書き |

満杯で未存在名putは失敗、既存名の上書きは可能。0 byteファイルも1項目と専用blockを使う。
getの容量不足、get/removeの欠落名、全操作の不正名・媒体形式不正ではwriteしない。新規名へのputは空きがあれば可能。
get失敗では呼出側の転送先と実長出力を保持する。
get成功は実長だけを書き、残り容量分は保持する。容量0は実長0のファイルだけ成功する。
removeは領域再利用のための削除で、データの安全な消去ではない。

putのdata成功後にdirectory書込が失敗すると、既存名では旧長さのまま新dataが見える場合がある。
新規では未参照dataだけが残る場合がある。directory自体の部分writeでは他項目も壊れる可能性がある。
従って失敗後の旧ファイル・他ファイル保持は保証しない。成功時は他項目・他data・header・予約blockを保持する。
putの呼出元本文は成否とも保持し、成功したときだけSaved.等を出す。
Lの成功条件に電源断耐性を含めず、正常I/Oでの再起動復元と、検査/読込失敗時の本文保持を区別する。

### VMサブルーチンの共通規約

fs_put/fs_getはCALLIで呼び、R0=転送領域、R1=名前、R2=長さ/容量。
R0=0/1で復帰し、fs_get成功時だけR2=実長、それ以外のR2は入力値を保持する。
fs_removeはR1=名前、戻りR0=0/1、R2保持。R1/R3〜R7とzero flagはscratch。
SPは呼出前へ戻す（RETによる通常復帰）、実行状態は継続。SYSCALL 14/15のレジスタ保持とは区別する。
fs_mount/fs_format/fs_listの内部部品ABIは[Day 51の詳細規約](051-disk-directory.md#l2詳細規約2026-12-02)を参照する。
Day 51のfs_mount/fs_listはR0=0成功/1読込I/O失敗/2形式不正、fs_formatは0成功/1書込失敗を返す。
L3がfs_mount/fs_listの失敗種別をどう受け、公開操作の0/1やconsole通知へ対応させるかは、[下記のL3詳細規約（D4）](#l3-detail-proposal)に規約を示す。

各呼出側は有効なメモリ範囲を渡し、本文・名前・コード・FS作業領域・スタックを重ねない。
put/removeでは本文/名前を保持、getでは成功時の実長分以外の本文と名前を保持する。
全操作でFS作業領域は変更可能。get失敗時の「本文保持」は全VMメモリ保持ではない。
FS部品は上限を検査するが、不正ポインタを隔離するOSのメモリ保護は提供しない。

新fs-consoleはmkfs YES / ls / put name text / get name / rm name / quitを持つ。
putの実演本文は最大63 byteの1行＋LF（空本文ならLFだけ）とし、getは同じテキスト形式を検査して表示する。
汎用FS部品の0〜512 byte/NUL等は専用部品テストで検査し、consoleの表示制約と混同しない。
入力全体は127 byte上限を継承し、長すぎる入力・不正名を切り詰めて保存しない。
consoleの通知・引数分割・一覧/表示形式は[下記のL3詳細規約（D2・D4・D5）](#l3-detail-proposal)に示す。D2の入力・分割とD4の失敗値・通知は規約とし、D5の表示条件も規約とする。

<a id="l3-detail-proposal"></a>

## L3詳細規約（2026-12-03）

この節は既定の媒体形式・公開ABIを実装可能な単位へ具体化する詳細規約である。
D1は新fs-consoleへの既存部品の同一ABIでの複製、D2は下記の入力・分割、D3は部品構成・処理順、D4は失敗値・通知、D5は本文の表示条件、D6はメモリ配置、D7はstackの最大3段・12 byte、D8は部品・統合・回帰の検証を規約とする。上の共通規約を保持し、各項目の設計理由を示す。
読者は、名前から項目・data blockを選び、書込順序と失敗時の保証を追えることを目標とする。

| # | 項目 | 規約 | 比較・理由 |
|---|---|---|---|
| D1 | 入口・流用（規約） | 新programs/fs-console.asm/.bin。asmを手で編集する正本とし、分岐はラベルで記述してsmall-asmでbinへ変換する。helpを加え、051のmount/format/list・validator・入力・比較・十進表示を同一ABIで複製。052のmountとvalidatorは追加でR2を保持 | 旧fs-inspectを差し替えず段階の境界を残す。共通ライブラリ化は行わない。assemblerはラベル定義数の上限だけを1024へ拡張し、ISA・構文は保持する |
| D2 | 入力・分割（規約） | 下記の半角空白による厳密な分割。空本文putを許し、本文の空白を保持 | 全引数trimは保存本文を変える。引用符・escape・複数行入力は導入しない |
| D3 | 部品と処理順（規約） | 引数検査→毎回mount→検索→操作。下表のleaf helperと固定scratchを使う | 不正引数で媒体を開かず、毎回の全directory検査で古いcacheや先頭だけの検索を避ける |
| D4 | 失敗値・通知（規約） | put/get/removeはmountの1/2をともに公開失敗1へ変換、無出力。consoleは操作別の失敗通知。lsだけ051の1/2区別を継承 | 公開0/1に追加のエラーABIを持ち込まない。原因別通知を増やす案では別途詳細状態の契約が必要 |
| D5 | 表示（規約） | getは1〜64 byte、末尾LF、手前最大63 byteにNUL/CR/LFなしを全検査してから本文を1行表示 | 汎用FSの任意byteとconsoleの1行表示を分け、途中まで表示してから拒否することを避ける |
| D6 | メモリ（規約） | FS作業0x4000〜0x47FF、転送0x5000、名前0x5200、入力0x5300、console状態0x5400。内訳は下表 | 051のscratchとL共通配置を保持し、保存引数とcalleeの退避先を分離する |
| D7 | stack（規約） | main→公開FS操作→mount→validatorの最大3段・12 byte。新helperはleaf、PUSH/POPによる追加stackは使わない | 051と同じ最小SPで追える。ループ状態は固定scratchへ退避する |
| D8 | 検証・生成物（規約） | 同一VM命令の部品確認→console統合→再起動/生成物/既存回帰。件数・サイズは実装後に集計 | hostのFS模倣を検査する代用を避け、故障位置と保持対象を明示する |

### D1・D2: 入力と引数の分割規約

起動時は `FS> ` のみ（末尾改行なし）。起動時のmount/formatは行わない。
051のfs_read_lineを同じ配置・ABIで使う。最大127 byte＋NUL、CRを無視してLFで確定する。
超過/NULはLFまで消費してInput rejected.、途中EOFは既存のinput EOF＋LFで停止し、未確定行を実行しない。
先頭空白や末尾空白の自動trimは行わない。コマンド名は小文字完全一致、区切りは半角空白1 byteだけ。

- help / ls / quit / mkfs YESは行全体が完全一致したときだけ有効。余分な引数・空白はUnknown command.。
- get name / rm nameはコマンド後の半角空白1つと、空白を含まない名前1つだけ。名前末尾の空白も不正名とする。
- put nameは空本文。put nameの直後に半角空白がある場合、その1つを区切りとして残り全体を本文とする。put nameとput name＋末尾空白1つは、ともにLFだけを保存する。
- 例えばput memo.txt＋空白2つ＋aは、本文の先頭空白1つとaとLFを保存する。本文末尾の空白も保存する。名前の前の余分な空白は空の名前になり拒否する。
- 名前は1〜31 byte、先頭ASCII英数字、後続は英数字・`.`・`_`・`-`。最大32 byteだけを調べ、NULなしを拒否し、切り詰めない。
- put本文は入力のCR除去後で0〜63 byte。NULは行全体拒否、LFは確定であり本文に含めない。その他のbyteはそのまま保持し、LFを1つ追加して実長1〜64とする。
- put/get/rmの語だけ、または語＋空白の後に名前がない場合はInvalid name.。これらの語の後に空白以外が続く場合は未知コマンドとする。例えばputxはUnknown command.。
- putは名前の検査を先に行い、その後本文長を検査する。名前・本文・入力の拒否では媒体I/Oなし。引用符は特別扱いしない。

### D3・D4: FS部品の契約・処理順規約

部品構成・処理順はD3、失敗値・通知の対応はD4の規約とする。

公開fs_put/fs_get/fs_removeのレジスタ契約は上記の共通規約を維持する。
052に複製するfs_mount、validate_header、validate_directoryは、051と同じ検査・戻り値を保持し、レジスタ割当てだけを変更してR2も保持する。051の元サンプル・ABIは変更しない。validate_fs_nameもR2を保持する。
fs_put/fs_getのR2は0〜512、fs_removeのR2は任意で保持する。入力名は最大32 byte以内のNULと文法を検査する。
無効名、長さ/容量513〜UINT32_MAXはR0=1、R2保持、媒体I/Oなし。
有効ポインタ・領域非重複は呼出側の義務であり、任意の不正ポインタを安全に拒否する機能は加えない。
公開部品は画面出力しない。fs_mountの1/2はどちらもR0=1で返し、補助エラー番号は公開しない。
fs_listは051どおりR0=0/1/2と成功時の一覧表示を保持する。fs_formatは0/1を保持する。

| 部品 | 入力・結果 | 副作用・呼出し |
|---|---|---|
| validate_fs_name | R1=有効な32 byte領域。R0=0有効/1不正 | 名前とR2保持、媒体I/O/出力なし、leaf。R1/R3〜R7/flagはscratch |
| find_fs_entry | mount成功済みdirectory、R1=検査済み名。R0=一致項目0〜7/未存在8、R3=最小空き0〜7/空きなし8、R2保持 | directory/名前保持、leaf。R1/R4〜R7/flagはscratch。操作前の全検査を省略する入口にはしない |
| fs_put | R0=本文、R1=名前、R2=長さ。R0=0/1、R2入力値保持 | validate_fs_name / fs_mount / find_fs_entryを順次呼ぶ。以後は内部ループとsyscallのみ |
| fs_get | R0=転送先、R1=名前、R2=容量。R0=0/1、成功時だけR2=実長 | 同上。容量/実長/paddingの全検査後だけ呼出側へコピー |
| fs_remove | R1=名前。R0=0/1、R2入力値保持 | validate_fs_name / fs_mount / find_fs_entryを順次呼ぶ。検索後はdirectory項目を0にしwriteする |

find_fs_entryはR2を保持し、最小空きをR3へ返す。put/getはR3を受けて空き項目を選び、入力R2は固定scratchへ保存する。
fs_removeはR2を退避せず、名前検査→mount（両validatorを含む）→検索入口→削除の全呼出し経路で一切書き換えないことで保持する。
共通ABIでscratchとしたレジスタの保持を呼出側へ約束しない。すべてRETで通常復帰しSPを戻す。
新FS部品は呼出側の本文/名前/コード/定数を保持し、get成功時だけ実長分の転送先を変更する。
作業領域・使用済みstackは成否とも変更可能。固定scratchを使うため再入可能・並行実行可能とはしない。

1. 引数を保存して名前と長さ/容量を検査し、fs_mountでblock 0→1を全検査する。最初の失敗で復帰し、header不正時はdirectoryを読まない。
2. find_fs_entryは8項目を順番に走査し、同名と最小空きを返す。大文字小文字を区別する。後続項目の不正や重複はmountで既に拒否されている。
3. putは同名なら同じ項目、未存在なら最小空き、空きなしなら失敗する。0x4400の全512 byteを0で埋め、実長だけ本文をコピーする。block 2+iへ512 byte writeし、成功後だけdirectory内の当該64 byteを正規形へ構築しblock 1全体をwriteする。既存data/paddingをreadして上書きを妨げることはしない。
4. getは未存在・容量不足ならdataを読まず失敗する。block 2+iを0x4400へ512 byte readし、実長〜511のpaddingをすべて検査する。実長512ならpadding検査は空。成功後だけ実長分を転送先へコピーし、R2=実長とする。実長0でもdata readと全512 byteのpadding検査を省略しない。
5. removeは未存在なら失敗。当該64 byteを0にしてblock 1全体をwriteし、data blockへread/writeしない。
6. I/O失敗はその時点で終了し、再試行・rollback・自動formatをしない。次の操作は引数が有効なら必ず再mountする。putのdata書込失敗ではdirectoryを書かない。directory write失敗後の媒体保持は保証しない。

正常I/Oでの要求列はputがR0,R1,W(2+i),W1、getがR0,R1,R(2+i)、removeがR0,R1,W1（各R/Wはblock要求）。
不正引数では要求なし、未存在get/remove・満杯新規put・容量不足getはR0,R1だけとなる。
ここでR0/R1はblock番号の略記であり、レジスタ名ではない。

### D5: consoleの通知・表示規約

保存・読込・削除の成否通知とlsの失敗種別の区別はD4の規約とし、本文の表示条件はD5の規約とする。

通知は各末尾LF、quit/EOF以外はFS>へ戻る。入力echoは端末の機能としてstdout期待値へ含めない。

| 条件 | stdout |
|---|---|
| put/get/rmの名前不正・欠落 | Invalid name. |
| 名前が有効でput本文64 byte以上 | Text too long. |
| fs_put成功 / 失敗 | Saved. / Save failed. |
| fs_get失敗（欠落、I/O、媒体形式、padding等） | Load failed. |
| fs_get成功だがconsoleの1行形式ではない | Invalid text. |
| fs_get成功かつ1行形式 | 本文byte列＋LFだけ。見出し・追加の成功通知なし |
| fs_remove成功 / 失敗 | Removed. / Remove failed. |
| mkfs YES成功 / 失敗 | Formatted. / Format failed. |
| lsの戻り1 / 2 | Read failed. / Invalid filesystem. |
| ls成功 | 051と同じEmpty.または項目順の名前＋空白＋十進長＋ bytes＋LF |
| 未知・空行・完全一致コマンドの余分な引数/空白 | Unknown command. |
| 入力超過/NUL | Input rejected. |
| quit | Goodbye from fs console＋LF、続いて既存HALTのCPU halted.＋LF |

getは容量512でfs_getを呼ぶ。1行形式は実長1〜64、最後のbyteがLF、それより前にはNUL/CR/LFがないこと。
全体検査後、転送領域の末尾LFをNULへ置き換え、既存の文字列出力で本文＋LFを出す。
LFだけのファイルは空行1つ。0 byteファイル、65 byte以上、複数LF、末尾LFなし、NUL/CR入りはInvalid text.。
FS部品のget成功とconsole表示拒否は別の結果であり、表示拒否でも媒体へはwriteしない。
内部の転送bufferは変わり得るが、consoleに編集中本文の保持という状態は持たせない。
不正な任意byteを未検査のまま文字列syscallへ渡さず、部分表示も行わない。

helpは次の7行（各末尾LF）。

```text
help: show commands
mkfs YES: erase disk and initialize filesystem
ls: list names and lengths
put name [text]: save one line
get name: show one line
rm name: remove a file
quit: exit
```

公開FS操作は原因を0/1へ集約するため、満杯・欠落・形式不正・I/O失敗をconsoleで個別通知しない。
原因別通知を優先する別案では、公開R0=0/1を保持したまま別の状態出力を定義する必要がある。
lsの既存通知の区別は保持し、FS自体の成功とテキスト表示の可否も上表で分ける。

### D6・D7: 作業領域と呼出し規約

FS作業領域と呼出側領域の配置・分離はD6の規約とする。stackの最大段数と終了時SPはD7の規約とする。

| 範囲 | 用途 |
|---|---|
| 0x0000〜0x3FFF | コード/定数、末尾の次<=0x4000 |
| 0x4000〜0x41FF | header |
| 0x4200〜0x43FF | directory |
| 0x4400〜0x45FF | put構築/get読込/format全0用512 byte、操作は逐次実行 |
| 0x4600〜0x461F | 051 validator専用 |
| 0x4620〜0x463F | 051 list専用 |
| 0x4640〜0x465F | 051 format専用 |
| 0x4660〜0x467F | 051十進表示専用 |
| 0x4680〜0x46BF | 公開操作の保存R0/R1/R2・項目番号・実長・copy位置・復帰状態（最大16 word） |
| 0x46C0〜0x46DF | 名前検査/検索helper専用（最大8 word、同時使用しない） |
| 0x46E0〜0x47FF | 予約、L3では変更しない |
| 0x5000〜0x51FF | consoleの転送512 byte |
| 0x5200〜0x521F | consoleの名前32 byte、コピー前に全0化 |
| 0x5300〜0x537F | 入力127 byte＋NUL |
| 0x5380 / 0x5381 | 入力超過/NUL検出フラグ |
| 0x5400〜0x541F | 呼出側consoleの分割/長さ/表示用（最大8 word、FS操作を跨ぐ状態） |
| 0xFFFF4〜0xFFFFF | 最大3段のCALLI復帰アドレス |

各状態は使う前に初期化する。wordは4 byteとして確保する。保存R2のbyte操作による格納/復元はput/getの0〜512に限る。fs_removeの任意32bitのR2にはこの退避方法を適用せず、全呼出し経路で書き換えない。ポインタは有効メモリ範囲の値をbyte列として保存できる。
上記scratch内で実装時に使う個別offsetをソースと検証に明記し、範囲を越えて退避しない。
put/getの入力R2はcalleeのscratch破壊から守り、失敗時も復元する。removeのR2は全経路で保持する。
呼出側consoleの状態は0x5400〜0x541Fへ置き、FS作業領域0x4000〜0x47FFと重ねない。
FS部品は呼出側のこの状態領域を保持する。FS作業領域全体が成否とも変更可能という共通契約に例外を設けない。
L3が新たに使用する0x4680〜0x46DFは051では予約だった範囲であり、旧fs-inspectの保持規約は変更しない。
main→fs_put/get/remove→fs_mount→validator、またはmain→fs_list→fs_mount→validatorが最大3段。
名前検査/検索は公開操作から順次呼び、validatorからさらにhelperを呼ぶ構造にはしない。
quit時SP=0x100000、最小SP>=0xFFFF4。入力EOF時はmain→fs_read_lineの1段が残りSP=0xFFFFC。
実装後に全CALLI経路・最小SP・終了SP・領域外保持を検証する。

### D8: 検証計画と未測定事項

部品テストはconsoleへ組み込む同一のVM命令列を抽出して呼ぶ。
fixture・期待byte列はhostで作ってよいが、検索/保存/取得/削除をhost実装で代用しない。
ケース名・要求列・レジスタ/メモリ・媒体全byteを記録し、失敗を含む生ログを残す。

- 名前: 0/1/31/32 byte、32 byte内NULなし、先頭/後続文字種、大小文字、終端後の入力領域保持。不正引数のI/Oなしを確認する。入力名のNUL後byteは参照せず、directoryへは正規の0 paddingを構築する。
- 長さ: put/get容量0/1/255/256/511/512、513/UINT32_MAX拒否。0〜512の全実長でput→getし、00〜FF反復・全0・全FF・NUL/CR/LFを含む任意byteを照合する。
- 項目: 空き0/1/8、穴、最小空き選択、満杯新規拒否/既存上書き、全8項目それぞれの上書き/削除/再利用。長い本文から短い本文への上書きでpadding全0を確認する。
- 保持: putは本文/名前、getは失敗時に全転送先とR2、成功時に実長外の領域と名前、removeは名前/R2を保持。容量0/実長0でもdata readと全padding検査を確認する。
- R2保持: 0、0xFFFFFFFF、0x12345678、0x80000000等を使い、複製したmount・両validator・validate_fs_name・find_fs_entryの入口、およびfs_remove全体の成功と各失敗経路（不正名、header/directory読込失敗・形式不正、欠落名、directory書込失敗）でR2保持を確認する。find_fs_entryはR3の最小空き結果も検査する。
- 故障: 各操作のheader/directory読込、getのdata読込、putのdata/directory書込、removeのdirectory書込へ要求単位の失敗を注入。最初の失敗後に要求なし、R0/R2、通知、VM継続を確認する。hostのopen/seek/read/write/closeや部分writeは050回帰で確認し、write失敗時の旧媒体保持を期待しない。
- 内容不正: header不正時directory未読、directory後半不正/重複時検索前拒否、getの最初/最後/中間padding非0を拒否して転送先保持。mount/lsはdataを読まず、putは旧dataのpadding不正でも正常上書き可能。本文実長内の破損は検出保証に含めない。
- 再読込: 成功後に媒体を破損、失敗後に修復、書込失敗後に次の操作を行い、cache不使用と毎回のmountを確認する。I/O成功時には当該操作に必要なblock以外の全媒体byteを保持する。
- console: 全コマンド、厳密なYES、空白/空本文/引数欠落/不正名、本文63/64、入力127/128、CRLF/NUL/途中EOF、拒否後の次の入力を確認する。getはLFだけ/63 byte＋LF、0 byte/65 byte以上/複数LF/NUL/CR/末尾LF欠落で全文表示または無部分表示の拒否を照合する。
- 統合: 新規put→quit→別VM起動get、上書き→再起動、満杯、rm→最小空き再利用、直接/monitor復帰、全stdout/stderr/終了コード、SPと領域外保持。formatは使い捨て媒体だけを使う。
- 生成物: fs-console.binの命令数/文字列/総byte数と末尾<=0x4000、再アセンブル全byte一致、独立ビルドVM/assembler、Makefileの通常入口を確認する。
- 回帰: 051完了時の既存セット（050を含む）、自己テスト、既存binのcmp、047/049の独立ビルド確認に、051のVM部品/I/O検証を加える。旧ケース・期待値・旧binを保持する。

読者の確認はローカル作業ディレクトリのdisk.imgと画面通知で完結させる。
初期化してよい媒体でのみmkfs YES→put memo.txt hello→ls→quit、別起動でget memo.txt→rm memo.txt→lsと進める操作を想定する。
既存媒体を自動削除/formatせず、読者へ一時ファイルの手動解析を要求しない。
実装後の実行手順はprograms/README.mdへ集約する。

仕様上の未決事項はない。テスト件数、命令数、binサイズ、実際のCALLI経路/SPの測定結果は下記に示す。
053のeditor接続の詳細は本カードの対象外とする。

## 実測結果（2026-12-03）

fs-consoleと公開put/get/removeを実装した。新VM部品3,780ケース、複製した051部品2,223ケース、
console統合128ケース通過。0〜512の全実長で00〜FF反復・全0・全FFを保存/取得し、媒体全byteと転送先を比較した。
removeのR2は0/0xFFFFFFFF/0x12345678/0x80000000で成功・各失敗経路と各helperを検査し、命令ごとに保持を確認した。
複製部分はdirectoryのR2→R0、mountのR2→R3というレジスタ置換だけで、元051の検査内容と一致する。
コード/定数は3,054命令12,216 byte＋25文字列587 byte＝12,803 byte。末尾の次0x3203<=0x4000。
asmを正本とし、ラベル定義数1024のassemblerで464ラベルの名前付き分岐を組み立てる。
通常/独立ビルドassemblerの出力一致、独立ビルドVM、既存回帰、自己テスト、既存cmpと047/049-smokeを確認した。
最大CALLI3段・12 byte、最小SP=0xFFFF4、quit後SP=0x100000、入力EOF後SP=0xFFFFC。
main→公開操作→mount→validatorと、main→list→mount→validatorが最大経路である。
検索は単一のfind_fs_entry入口（R0一致項目/R3最小空き、R2保持）とする。新検索・名前検査はleafであり、追加PUSH/POPはない。FS予約領域と呼出側状態を保持する。
通常I/Oの別VM再起動で新規/上書き後の復元、直接/monitor復帰、故障後の再読込を確認した。
操作手順は[programs/README](../../programs/README.md#day-52-名前付きファイルの保存読み込み削除)、
検証構成は[テスト解説](../test-code-explanations/052-fixed-slot-filesystem.md)に示す。

## 記事との対応・対象外

第32回への仮配分。記事の目的・実演・後続へ分ける内容は`articles/ROADMAP.md` のL記事配分節を参照する。
L全体の対象外はDay 50仕様に従い、常駐OS・shell接続・画面編集を追加しない。
