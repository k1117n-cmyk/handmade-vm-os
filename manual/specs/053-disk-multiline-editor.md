# Day 53: 自作FSと複数行editorの接続（段階L4）

## 状態・対象・完了条件

2026-12-03の詳細仕様（2026-12-11更新）。共通仕様はDay 50に従う。新editor専用の配置はD2を基準とし、コード/定数の末尾の次<=0x5000、editor作業域0x5000以降、FS作業域0x6000〜0x67FFを規約とする。正本はGit管理のasmとする。2026-12-11、新配置への移動と部品・1操作接続の検証を完了した。両接続入りprobeは18,481 byte。対話用mainと全体検証は同日の[全体実績](#editor-interactive-stage9)を参照し、D6の旧配置実績とは区別する。
D1は、Day 52のFSを元に新editor専用の共有FS断片を作り、includeで組み込む方針とする（2026-12-05改訂）。既存fs-consoleはDay 52の単一asmのまま変更しない。includeの規約と確認計画は[include仕様](053-small-asm-include.md)のI1〜I8に従う。
D2の個別アドレス割当て・予約範囲とD3のload接続は規約とする。2026-12-03、saveは[保存失敗からの復旧方式](053-disk-editor-recovery.md)へ改訂し、媒体全体を保存・復旧の単位とする方針を規約とする。保存順序・管理入口等は復旧仕様と復旧hostサービスの規約に従い、従来の直接保存経路は新editorへ実装しない。2026-12-04、D4-Aの入力解析/確認解除は規約とした。D4-Bの通知/照合UIは2026-12-04に規約とした。D5の復旧呼出し順/状態保持/CALLIは2026-12-04に規約とし、D6の部品/接続/復旧検証は2026-12-04に確認計画とした。D7の生成物/回帰条件は2026-12-04に未実行の確認計画とした。2026-12-05、[収容の再試算](#d2-capacity-2026-12-05)で上限を超える見込みとなったため、D2の収容は新editor専用の共有FSを省コード化する案Aを規約とした。共有FSの3断片作成と省コード化は2026-12-05に実施した。host記録基本部品は実装済み（[範囲](053-recovery-host-services.md#record-core-stage3)）。2026-12-06にhost媒体部品と公開dispatchを実装・部品検証した（[範囲](053-recovery-host-services.md#media-stage4)）。2026-12-10、VM入口とブロック接続・終了/親子を実装しmacOSで検証した（[範囲](053-recovery-host-services.md#vm-stage5)）。Linux対応・検証は保留。editor全体生成物は[全体実績](#editor-interactive-stage9)を参照。2026-12-10、editor基本部品を実装・検証した（[範囲](#editor-parts-stage6)）。2026-12-11、save・backup・loadの経路を実装・検証した（[範囲](#editor-storage-stage7)）。同日、復旧・記録管理の1操作接続を実装・検証した（[範囲](#editor-recovery-stage8)）。
編集・保存・終了・再起動・明示loadによって、同じ行数・各行のbyte列・空行を復元できることを完了条件とする。

## 基準と保持する約束

[機械状態](000-machine-state.md)、[Day 49](049-multiline-storage.md)、
[Day 50仕様のL全体設計・共通規約](050-block-storage.md)を基準にする。
既存ISA/syscall/サンプルとDay 49の規約を保持する。L共通の13仕様項目・配置・検証計画はDay 50仕様を参照する。
段階別カード: [50: L1](050-block-storage.md) / [51: L2](051-disk-directory.md) / [52: L3](052-fixed-slot-filesystem.md) / [53: L4](053-disk-multiline-editor.md)。

## L4: editorとの接続

新programs/disk-multiline-editor.asm/.binを直接/monitorで起動する。
Day 49のコマンド・8行×64 byteスロット・LF変換・失敗時保持を引き継ぐ。
save/load [name]はFS部品put/getを呼び、既定lines.txt・明示名は操作ごと・起動時0行・自動load/saveなし。
同名hostファイルを12/13で読むfallbackは設けず、旧stored-multiline-editorはそのまま残す。
不正/未初期化媒体はSave failed./Load failed.として続行し、editor内でformatしない。

get成功後も実長範囲だけを別の行列へ復号し、LF/行数/行長/CR/NULの全検査後だけ本文を反映する。
媒体のI/O/形式が正常でも、ファイルの行形式が不正ならLoad failed.で本文を保持する。
0行・空行・末尾空行・最大512 byteの区別をそのまま保つ。

<a id="l4-detail-proposal"></a>

## L4詳細仕様（2026-12-03）

### 規約と確認計画の一覧

| 項目 | 規約・確認計画 | 設計理由・確認の観点 |
|---|---|---|
| D1: 部品の組込み（3断片構成/テスト対応は規約・作成手順は確認計画） | K2 editorを土台とし、includeで新editor専用の共有FS断片を組み込む。断片はDay 52のfs-consoleから複製し、fs-console.asm/binは変更しない。3断片の構成と初版の範囲はI8のF1規約に従う | ファイルをまたぐラベル解決を学ぶ。Day 52のサンプルのコードと生成物を、その段階の説明・手順のとおり保持したまま、新editor側だけでFSを部品化・改良できる |
| D2: 配置と収容（規約。2026-12-11に案Dへ改訂） | editor作業域は据置、FS作業域は0x6000〜0x67FF、コード/定数は連続配置で末尾の次<=0x5000 | 共有FSの省コード化後も旧上限では不足する。表示とeditor状態の配置を保ち、FS作業域だけを移す |
| D3: save/loadの接続（規約） | loadはget→decode→commitを保持。saveは本文復旧記録→媒体の作業コピー上でput→全体置換の規約に従う | 失敗時の本文救出と、書込み途中の実媒体破損を防ぐ |
| D4: 入力・通知・失敗保証（D4-A/Bは規約） | K2の編集・名前準備を継承し、復旧操作の入力解析/確認解除はD4-A、操作通知/照合UIはD4-Bの規約に従う | FSと行形式の失敗をeditor上では同じ通知にし、旧hostファイルへのfallbackや自動formatを設けない |
| D5: scratch・スタック | 新editor専用FS作業域0x6000〜0x67FFをeditor状態と分離。最大CALLI3段/12 byte、追加PUSH/POPなし | FSがscratchレジスタを壊しても、本文や次のコマンドに必要な状態を固定領域から再設定できる |
| D6: 検証内訳（確認計画） | K2の編集/変換期待値と052のFS期待値を入口asmと取込み先の展開内容から抽出した命令へ適用し、接続固有ケースを追加する | 別言語のFS/行変換で実命令の代用をせず、媒体全byteと本文保持を別々に照合する |
| D7: 生成物・回帰（確認計画） | 新binの再アセンブル一致、独立ビルド、直接/monitor起動、旧回帰を確認する | 命令数・サイズ・件数・最小SPは実装後の測定値とし、仕様上の試算を成功実績にしない |

### 対話用mainの入口契約（2026-12-11）

mainはinitialize_editorを1回呼び、command_loopでprompt→read_lineを繰り返す。
NUL/超過は識別前に確認を解除しEdit failed.とする。管理7操作はraw入力を
変更しないstorage_matches_commandで照合し、保存3操作はstorage_dispatch、
復旧4操作はrecovery_dispatchへJUMPする。両断片はprepare_management_inputを
1回だけ呼ぶ。storage_done/recovery_doneはcommand_loopへJUMPして戻る。
mainは管理操作の前にsplit_lineやclear_confirmationを呼ばず、YES確認の消費を
管理解析へ委ねる。未知/編集入力ではclear_confirmation→split_lineの順とし、
K2の編集制御を実行する。成功した編集だけが既存edit_lineにより本文退避flagを無効化する。
全FS呼出しをmain段のまま保ち、制御全体をCALLIで包まない。通常quitは
未復帰CALLIなしでHALT、未完入力のEOFはread_line内のSYSCALL 2で停止する。
この契約はD4/D5の具体的な接続で、配置・通知・失敗保証を変更しない。

### D1: includeによるFS共有

新programs/disk-multiline-editor.asmはK2の入力・編集・表示・名前準備・encode/decode/commitを土台にする。
052のvalidate_header、validate_directory、fs_mount、validate_fs_name、find_fs_entry、
fs_put/fs_get/fs_removeと内部ラベル・name_first/name_restを取込み対象とする。これらはDay 52のfs-consoleから新editor専用の共有FS断片へ複製し、fs-consoleは変更しない。3断片の構成と初版の範囲はinclude仕様I8のF1に従い、テスト対応はF2に従い、作成順序と検証条件はF3の確認計画に従う。
FSは052と同じABI・検査順・媒体形式・書込順序・R2保持を使う。
fs_removeは既存部品ベクトルの適用のため残す案とし、editorにrmコマンドを加えない。
fs_read_line/fs_format/fs_list/print_lengthやconsoleの入力/通知は新editorへ組み込まない。
名前準備とFS内部の名前検査は、入力正規化と公開部品の引数検査として両方残す。

includeの構文・パス・ラベル・診断・検証の詳細は[small-asm include仕様](053-small-asm-include.md)を参照する。
分岐/CALLIは名前付きラベルを使う。ラベル上限1024とinclude以外の既存構文を保持する。
既存fs-consoleは共有断片へ移行せず、Day 52の単一asmを正本とする052の製作規約を変更しない。3断片の構成と初版の範囲はF1の規約とする。
共有断片の作成とその後の変更の前後で、fs-console.asm/binが変わらないこと（binの全byte一致）を検査する。
旧049/051/052のサンプルは保持する。断片の具体名・初版の範囲はF1の規約、テストの読込み方法はF2の規約とする。作成順序と検証条件はF3の確認計画とする。
共有断片の部品テストは、展開した断片から実命令を取り出し、公開の4操作（fs_mount/fs_put/fs_get/fs_remove）と媒体について052の部品テストと同じ期待値で検査する。内部helperのケースは公開操作を通すケースへ置き換える（include仕様F2）。052の既存テストはfs-console.asmを読むまま変更しない。
FSの具体的な3断片構成・共通展開によるテスト対応・作成手順は[include仕様の共有FS断片の構成と確認計画](053-small-asm-include.md#fs-split-layout)にF1〜F3として示す。F1のファイル名・初版の範囲とF2の共通展開/テスト入口は規約、F3の作成順序・検証条件は確認計画とする。断片は2026-12-05に作成した。

<a id="d2-layout"></a>

### D2: 新editorの配置と収容（規約）

以下は新サンプル専用。2026-12-11改訂。editor作業域を据え置き、新editor専用FS作業域だけを旧配置から+0x2000移す。コード上限は20,480 byte（末尾の次<=0x5000）とし、DをB/Cに先行させる。Bの重複整理とCの通知/help短縮は容量確保の必須工程に含めず、D4-Bの表示全文を保持する。
個別のアドレス割当て・予約範囲は下表の規約に従う。050のL共通配置節もこの規約を参照する。
旧049・051・052の配置は変更しない。

| 範囲（両端を含む） | 用途 |
|---|---|
| 0x0000〜0x4FFF以内 | 命令・定数。末尾の次<=0x5000 |
| 0x6000〜0x61FF / 0x6200〜0x63FF / 0x6400〜0x65FF | FS header / directory / data |
| 0x6600〜0x661F | validator専用 |
| 0x6620〜0x667F | list/format/十進表示用だった領域。新editorでは予約・変更しない |
| 0x6680〜0x66BF | 公開操作状態、最大16 word |
| 0x66C0〜0x66DF | 名前検査/検索helper、最大8 word |
| 0x66E0〜0x67FF | 予約・変更しない |
| 0x5000〜0x507F / 0x5080〜0x50BF | 入力128 byte / 編集用1行64 byte |
| 0x50C0 / 0x50C1 / 0x50C2 | 本体行数 / 入力超過 / NUL検出フラグ |
| 0x50C3〜0x50FF | 予約・変更しない |
| 0x5100〜0x52FF | 本体行列512 byte |
| 0x5300〜0x531F | 名前32 byte、毎操作で準備 |
| 0x5320〜0x53FF | 予約・変更しない |
| 0x5400〜0x55FF | 転送byte列512 byte、終端NULを付けない |
| 0x5600〜0x57FF / 0x5800 | 仮行列512 byte / 仮行数 |
| 0x5801〜0x58FF | 未使用・変更しない |
| 0x5900〜0x597F | 復旧管理要求128 byte（T3） |
| 0x5980〜0x5990 / 0x5991 | 現本文の退避ID 17 byte / 対応の有効flag |
| 0x5992 / 0x5993〜0x59A3 | 確認種別1 byte / 確認ID 17 byte |
| 0x59A4〜0x59B4 | 処理中の新ID 17 byte |
| 0x59B5〜0x5FFF / 0x6800〜0xFFFF3 | 予約・未使用、変更しない |
| 0xFFFF4〜0xFFFFF | 最大3段の戻り先12 byte |

入力・行列・転送等のK2由来の割当ては、旧editor用アドレスへ一律0x3000を加える。復旧管理用の追加配置は[復旧仕様T5](053-disk-editor-recovery.md#host-detail-proposal)と上表に従う。新editor用のFS絶対アドレスは+0x2000移すが、block番号・長さ・媒体/記録形式・公開4操作の引数と戻り値・R2保持・host ABIは変更しない。旧FS/予約域0x4000〜0x4FFFはコード/定数に利用できる範囲となり、実行中はコード/定数の全byteを保持する。
FSの保持契約は052どおり、FS作業領域全体をscratchとして呼出側が扱う。
表の予約領域保持は、この新サンプルが使用する部品の実装・検証条件であり、汎用FS ABIに例外を設けない。
新editorは起動時に本体512 byteを0化して行数0とし、他の使用領域も参照前に初期化する。
復旧追加使用域0x5900〜0x59B4も起動時に0化し、退避ID対応・確認種別/ID・処理中新IDを無効化する。確認種別は0=なし/1=本文/2=媒体/3=forget。有効flagは0で無効とし、Q2の退避成功時に有効にする。各管理操作の前に要求0x5900〜0x597Fをclearし、T3の必要fieldを設定する。0x59B5〜0x5FFFと0x6800〜0xFFFF3を初期化対象へ含めず、FSの使用域は各公開操作の規約に沿って扱う。FS予約域を含めて一括clearしない。

収容の静的試算（2026-12-03）:
052ソースのvalidate_headerからfs_mount末尾までと、公開操作/helper部分は計2,289命令＝9,156 byte。
その分岐先は抽出部分内に閉じ、参照する名前表は63＋66＝129 byte。
K2既存binは3,323 byteなので、単純合算は12,608 byte（0x3140）で、0x4000まで3,776 byteの余地がある。
抽出FSの345ラベル、K2の148ラベル、追加名前表2ラベルは重複なしで計495定義。
これは既存ソースの組合せによる試算で、新binのサイズ・命令数・ラベル数の確定値ではない。
実装後は全命令/定数を実測し、収容しなければ配置やISAをその場で変更せず仕様へ戻す。

<a id="d2-capacity-2026-12-05"></a>

収容の再試算（2026-12-05）:
2026-12-03の試算は、editor側の大きさを既存K2のbin（3,323 byte）としていた。その後に規約としたD3のsave経路、D4-A/B、D5、[復旧仕様](053-disk-editor-recovery.md)のQ1〜Q5の分は含まない。
当時の規約に沿うことを意図した未完成の試作で実測した。試作が規約に合っているかの照合は行っていない。試作はincludeを使うため、include機能を加えた試作版のassemblerで組み立てた（include機能を持たない当時の製品assemblerでは再現できなかった）。binのサイズと、展開後のソースからの静的計数は一致した。未実装だった部分はD4-Bの表示全体、確認解除、実長分だけの退避比較である。

| 部分 | 命令 | 文字列 | 計 |
|---|---:|---:|---:|
| 共有FS 3断片（052のソースから計数） | 2,289命令＝9,156 byte | 2個・129 byte | 9,285 byte |
| editor固有（試作） | 1,448命令＝5,792 byte | 106個・2,196 byte | 7,988 byte |
| 合計 | 3,737命令＝14,948 byte | 108個・2,325 byte | 17,273 byte |

合計は上限16,384 byteを889 byte超える。試作内で重複する文字列246 byteを共用しても17,027 byteで、643 byte超える。未実装の表示・確認処理を加えると、さらに増える。
試作は最小必要サイズではない。ただし、当時の配置・上限・規約のままでは収まらない見込みとして扱った。ラベルは656定義で、上限1024以内に収まる。

この再試算を受けて、収容の対応として次の案を比較し、2026-12-05に案Aを規約とした。配置・上限・ISAは変更していない。

| 案 | 内容 | 影響 |
|---|---|---|
| A: 共有FSの省コード化（採用） | 配置・上限、FSのABI・媒体形式・R2保持、最大CALLI3段を保ったまま、新editor専用の共有FSの反復コードをループへ置き換えるなどして命令を減らす | 共有FSは新editor専用なので、既存fs-console.binは変わらない（2026-12-05のD1改訂による）。共有FSの部品検証を、公開の4操作と媒体について052と同じ期待値でやり直す必要がある。内部helperは名前や入出力を変えてよい |
| B: editor側だけの削減 | 既存binをすべて保持し、要求準備・制御経路・文字列の共用をeditor内で行う | 既存binへの影響はない。重複文字列の共用だけでは643 byte足りず、収まる見通しは不確か |
| C: 通知・helpの短縮 | D4-Bの通知とhelpの文言を短くする | D4-Bの規約改訂が必要で、利用者への表示が変わる |
| D: 配置・上限の見直し | 命令・定数の領域を広げる | FS作業領域0x4000〜0x47FFは052と共通の固定配置で、広げるにはFS側の配置変更かassembler機能の追加が要る。D2/D5の規約の大きな改訂になる |

2026-12-05にはAを採用した。削減の対象が最も大きい当時の共有FS命令部（9,156 byte）で、利用者に見える操作・表示・データ形式を変えずに済むためである。共有FSは新editor専用なので、既存のbinは変わらない。代償は、FSのソースがDay 52のfs-consoleと新editor用の2系統になることである。

案Aの規約（2026-12-05の省コード化。配置・上限とB/Cの順序は2026-12-11に上記D2へ改訂）:

- 省コード化は、新editor専用の共有FS断片（include仕様F1の3断片）にだけ行う。fs-console.asm/binと052の製作規約・既存テストは変更しない。
- 現行D2の配置と上限（命令・定数の末尾の次<=0x5000）、FSの公開4操作（fs_mount/fs_put/fs_get/fs_remove）のABI、媒体形式、R2保持、D5の作業領域・最大CALLI3段/12 byteを保つ。省コード化のために、ISAと、include仕様で定めた以外のassembler機能を追加しない。
- 内部helperは、名前や入出力を変えてよい。公開の4操作と媒体の期待値はinclude仕様F2に従って052と同じに保ち、作業の順序と確認はF3に従う。
- 削減の目標値は先に置かない。実装後に全命令・定数を実測し、20,480 byte以内であることをD7で確認する。
- 2026-12-05時点の対処順はB（editor側の削減）→C（通知・help短縮）だった。2026-12-11以降はD（FS作業域の移動・上限拡張）を先行し、B/Cを必須工程としない。Cの文言改訂は行わず、D4-Bの区別と表示全文を保つ。
- 現行D2の上限に収まらない場合も、配置・上限・ISAを実装中に変更せず仕様の判断へ戻す。

2026-12-05の共有FS実装測定: directory検査をループ化し、共有3断片は2,289命令・9,285 byteから1,322命令・5,417 byteへ削減した（文字列はいずれも129 byte）。公開ABI・R2保持・媒体形式・CALLI深度を保つ部品検証を行った。この時点ではB/Cの必要性と旧上限16,384 byte以内の全体収容は未確認だった。2026-12-11改訂後の全体収容はD7の実測で確認する。

実行命令数の代償も2026-12-05に実測した。8項目が使用中で、各31 byteの名前が30 byteの接頭辞を共有し、各長さ512 byteの正常媒体では、mount 1回は旧展開版128,492命令、省コード化後4,387,132命令だった。重複検査区間はそれぞれ7,982/4,264,575命令。比較用ポインタを0からINCでコピーするため、格納コードの削減と引換えに実行命令数が大きく増える。命令数はguest命令の計数で、host I/O内部の処理は含めず、SYSCALLも1命令として数える。

同じ媒体でmountを20回呼ぶdriverの実測は、旧版2,569,863命令、省コード化後87,742,663命令（呼出し側23命令込み）。同じdriver構成の23回相当は100,904,062命令の計算値となり、052ハーネスのsteps<100000000を超える。ハーネス上限は変更していない。後続の複数操作検証では、mountの呼出し回数とこの実行コストを考慮する。測定条件・空媒体等との比較は[共有FSの解説](../test-code-explanations/053-shared-filesystem.md#execution-cost)を参照する。

<a id="d2-combined-capacity-2026-12-11"></a>

#### 両接続断片を含む収容の部分測定（2026-12-11）

2026-12-11の[収容方式の比較と改訂内容](053-editor-capacity-proposal.md)を基に、新editor専用FS作業域の移動とコード上限20,480 byteをD2/D5〜D7へ反映した。以下の測定値は改訂前の配置・上限に対する結果である。

保存・復旧の両断片、editor基本2断片、共有FS3断片を各1回取り込んだ測定入口は18,417 byte（3,955命令×4=15,820 byte、126文字列2,589 byte、整列8 byte、721ラベル、末尾の次0x47F1）となり、旧上限16,384 byteを2,033 byte超えた。入口はHALT 2命令（8 byte）だけで、storage_done/recovery_doneを定義する。対話用mainのコマンド振分け・ループは含めない。旧配置ではコード/定数がFS作業域へ重なるため、実行用binとはせず組立て・サイズ・再生成一致だけを確認した。

新配置の部品・1操作接続は後掲の実測を参照する。収容方式改訂時のmain見積りは次のとおりで、実測は[全体実績](#editor-interactive-stage9)を参照する。既存調査のmain置換差分712〜856 byteを加えた19,129〜19,273 byteと、新上限に対する余地1,207〜1,351 byteは計画値で、mainの実測や収容保証ではない。移動前のprobe binは旧番地を参照するため、新規約へ適合した生成物として実行しない。配置移動後の部分probeの収容・SPは後掲の実績に分け、対話用mainを含む全体の収容・動作・SPは同日の全体実績を参照する。

### D3: 呼出し順と引数（loadは規約・saveの具体経路も規約）

saveの保存順序・管理入口・結果分類は[復旧規約](053-disk-editor-recovery.md)と[hostサービス](053-recovery-host-services.md)に従う。名前準備とencodeの後に本文記録を確保し、保存前媒体と作業コピーを用意してからVM側FSを更新・確定する。具体的なguest呼出し順/失敗分岐/保持先はD5の規約に従う。
転送R0=0x5400、名前R1=0x5300、実長R2=0〜512はFS部品の引数として保持する。従来の実媒体への直接fs_putで保存を終える経路は使わない。本文/行数は保持し、通知はD4-Bの規約に従う。

loadは名前準備後、R0=0x5400、R1=0x5300、R2=512でmainから直接CALLI fs_getする。
R0=1ならLoad failed.とし、decode/commitを呼ばない。
R0=0のときだけR2の実長でdecode_linesし、復号成功後だけcommit_linesする。
成功はLoaded.、復号失敗はLoad failed.。いずれもLF付きでコマンドループへ戻る。
get成功後もR2以外のscratchレジスタ/フラグは使い回さない。

encode/decode/commit・名前部品のレジスタ契約は049のVM変換部品規約を継承し、アドレスだけD2へ対応させる。
本体0〜8行、各本文0〜63 byte、NUL終端と0 paddingの不変条件を保持する。
LF形式は0行=0 byte、空行1つ=LF、末尾空行はその行のLFを持つ。最大8×64=512 byte。
decodeは実長範囲だけ読み、非空時の末尾LF、行長/行数、NUL/CRなしを全検査する。
復号領域を0化して組み立て、成功時だけ仮行数を更新する。失敗時も本体512 byteと行数は保持する。
commitは検査済み仮行列512 byteと仮行数だけを本体へ反映する。

### D4: 入力・通知・失敗時の境界

2026-12-04、入力解析と確認解除はD4-Aの規約とする。保存の失敗分類・復旧記録の成否・確定不明を含む通知は、[復旧規約](053-disk-editor-recovery.md)に沿うD4-Bの規約として定める。

Multiline>、help/show/insert/replace/delete/quitと既存編集通知、保存/読込の基本通知は049を継承する。復旧コマンドの追加通知と確定不明の表示はD4-Bの規約に従う。
save/loadの前後・区切りの半角空白を正規化し、名前が空ならlines.txt。
明示名はその操作だけに使う。1〜31 byte、先頭ASCII英数字、以後英数字/./_/-とし、
内部空白・タブ・パス・引用符・非ASCII・32 byte名を拒否する。大文字小文字はFSのbyte比較に従う。
入力127 byte上限、CR読み飛ばし、NUL/超過時にLFまで消費してEdit failed.、
途中EOFで未完コマンドを実行しない規則も保持する。

| 状態 | 通知・保証 |
|---|---|
| 名前準備失敗 | Save failed./Load failed.。FS呼出しなし、媒体保持 |
| 媒体欠落/サイズ不正/未初期化/形式不正、I/O失敗、満杯の新規保存、未存在load | 各操作の失敗通知。本文と行数を保持し続行 |
| FS get成功、行形式不正 | Load failed.。本文と行数を保持。get/decodeが使う作業領域は変更可 |
| save中の失敗/確定不明 | 本文/行数を保持し、復旧規約とD4-Bに従い操作結果/記録ID・状態を表示する。置換前は実媒体保持、公開・置換後の確定不明を成功へ変換しない |
| 起動/quit/EOF | 起動時0行。自動load/save/formatなし、媒体を変更しない |

不正な媒体をeditor内で初期化するコマンドは設けない。初期化は既存fs-consoleの明示mkfs YESで行う。
通常の保存/読込みは旧SYSCALL 12/13や同名hostファイルへ暗黙fallbackしない。明示的な復旧専用入口による本文退避・復元は[復旧仕様](053-disk-editor-recovery.md)の規約とD5の具体経路に従う。
本文不正をfs-consoleのInvalid text.へ振り分けず、K2どおりLoad failed.に統一する。

<a id="d4-input-proposal"></a>

#### D4-A: コマンド解析と確認解除（規約）

2026-12-04の規約。入力解析と確認状態の境界をQ1〜Q3/P4へ合わせる。通知の全文/一覧・照合UIはD4-B、復旧経路のscratch/CALLIはD5の規約に従う。D6/D7は2026-12-04の確認計画として保持し、実装後の結果は各部分実績と全体実績に分ける。

- プロンプト `Multiline> `、127 byte上限、CR読み飛ばし、NUL/超過時のLFまでの消費、未完入力のEOF停止を048/049どおり保持する。NUL/超過はコマンド識別前に `Edit failed.` とLFを出し、切り詰めた入力を実行しない。
- コマンドは小文字完全一致で、先頭と引数前後の半角空白を認める。引数間の区切りは1個以上の半角空白だけとし、タブを区切りにしない。コマンド直後がタブ等の場合は未知コマンド、認識済みコマンドの引数内のタブ/余分な引数はその操作の引数不正とする。
- show/insert/replace/delete/help/quitの解析は048/049を保持する。特にinsert/replaceは番号後の最初の半角空白1個だけを区切りとして除き、残りの本文の先頭/末尾空白やタブを保持する。名前/ID向けの空白正規化を本文へ適用しない。

| 操作 | 受け付ける引数 | 拒否・保持の条件 |
|---|---|---|
| save / load | なし、または名前1つ | 省略/半角空白だけならlines.txt。明示名はその操作だけ。名前不正でSave failed./Load failed.、FS/host呼出しなし |
| records | なし | 余分な引数を拒否。照会だけで本文/媒体/記録を変更しない |
| backup | 名前1つ必須 | 省略をlines.txtへ補完しない。名前不正で本文/媒体/記録変更なし |
| recover-text | ID1つ、またはIDとYES | ID省略/不正/追加引数/YES以外を拒否。実行前にQ2の本文保護とQ4の記録全検査 |
| recover-disk | ID1つ、またはIDとYES | ID省略/不正/追加引数/YES以外を拒否。実行前にQ5の復元元/現媒体/退避条件を再検査 |
| forget | ID1つ、またはIDとYES | P4の同じIDの確認と既知項目検査を要求。進行中IDへの操作を拒否 |

名前はASCII英数字で開始し、以後ASCII英数字/`.`/`_`/`-`、1〜31 byteとする。内部空白/タブ/パス/引用符/非ASCII/32 byte以上を拒否する。IDは小文字16進16桁と終端0を内部表現とし、ASCIIの `0000000000000000` も有効な値0のIDとして扱う。YESは大文字3文字の完全一致とし、yes/Yes/YESの後の追加トークンを拒否する。

例: `save memo.txt`、`backup draft.txt`、`recover-text 0011223344556677` とその直後の `recover-text 0011223344556677 YES` を受け付ける。`backup`、`records extra`、`recover-text 0011223344556677 yes` は認識済み操作の引数不正。`save` と名前のタブ区切りは049どおり未知コマンド。各操作の失敗文言のうち新規復旧操作の全文はD4-Bで定める。

##### 確認解除の規約

YESなしのrecover-text/recover-disk/forgetで対象・条件の確認に成功した場合だけ、Q3/P4の確認種別とIDを保持する。同じ確認種別・同じIDのYES付き入力が直後の1入力として成立した場合だけ実行する。実行開始前に確認を解除し、記録/本文保護/現媒体の条件を再検査する。実行失敗時も古い確認を復活させない。

「直後の1入力」をLFで確定した次の入力行とし、別コマンド、未知コマンド、空行、半角空白だけ、引数不正、NUL/超過で旧確認を解除する。別のYESなし確認は旧確認を解除してから新しい確認を行う。backup成功後も再確認が必要。EOF/quit/再起動では確認を保持しない。CRは入力中に無視するため、それだけで確認を別入力として消費しない。

解析拒否はhost入口/FSを呼ばず本文/行数/媒体/記録を保持する。本文に対応する退避IDはQ2どおり、成功した編集/load/recover-textと対応記録のforget削除開始だけで無効化し、解析失敗で無効化しない。現在の確認種別/IDと本文退避IDの対応は別の状態として扱う。

この規約の確認対象は引数数/各文字種/半角空白とタブの位置/YESの大小文字・ID不一致、127/128 byteとNUL/途中EOF、空行や失敗を挟んだ確認解除、insert/replace本文の空白保持である。入力の比較は固定byte列で行い、解析結果から期待値を生成しない。2026-12-10、基本部品の入力解析と確認消費を検証した。2026-12-11、確認画面の成立条件とhost再検査を1操作の接続probeで検証した。対話型editor全体は[全体実績](#editor-interactive-stage9)を参照。

<a id="d4-output-proposal"></a>

#### D4-B: 操作通知・確認画面・一覧/照合UI（規約）

2026-12-04の規約。通常操作の結果を読み、記録IDを選び、本文の復元と媒体全体の復元の影響を判断できる表示を定める。hostの結果番号・段階番号は画面に常時表示せず、利用者が次の操作を選ぶための状態を表示する。各表示行はASCIIとLF、動的なID/検査済み名/十進行数で構成する。`<id>` 等は置換項目で、括弧そのものは表示しない。

##### 操作結果と復旧記録

| 条件 | 先頭の結果行 |
|---|---|
| 通常save成功 / load成功 | `Saved.` / `Loaded.` |
| 通常save失敗 / load失敗 | `Save failed.` / `Load failed.` |
| save確定不明 | `Save uncertain.` |
| backup成功 / 失敗 / 確定不明 | `Text backed up.` / `Backup failed.` / `Backup uncertain.` |
| recover-text実行成功 / 失敗 | `Text recovered.` / `Recover text failed.` |
| recover-disk実行成功 / 失敗 / 確定不明 | `Disk recovered.` / `Recover disk failed.` / `Recover disk uncertain.` |
| forget実行成功 / 失敗 / 確定不明 | `Record forgotten.` / `Forget failed.` / `Forget uncertain.` |
| recordsの構文/列挙失敗 | `Records failed.` |

既存編集の `Edit failed.` / `Unknown command` / `Goodbye from multiline editor` とプロンプトは048/049のままにする。新規復旧コマンドの引数不正はその操作の失敗行を出し、host/FSを呼ばない。YESなしの確認に成功した場合は、上記の実行成功行を出さず下記の確認画面を出す。

save/backup/recover-diskの実行試行後は、先頭結果行に続いて `Recovery ID: <id>` を出す。新IDを確保できた証拠がなければ `Recovery ID: none` とし、値0の有効IDをnoneへ変換しない。save/backupではさらに `Text record: <state>` を出す。stateは下記の記録状態語とし、成功した本文公開で分かる情報または正常なMETAの結果を使う。確認できなければunknownとする。解析拒否で新IDを作っていない場合は先頭失敗行だけとする。

保存結果を先に退避してからMETA等で補足する。補足照会が失敗しても先頭の結果行を変更せず、確認できない補足だけunknownにする。保存が失敗/確定不明なら後のMETA成功でも成功へ変えない。同期済み公開の一時名除去失敗は、先頭成功行のまま `Cleanup pending.` を追加する。後片付け状態の照会だけ失敗したら `Cleanup status unavailable.` とする。

確定不明では `Use records to inspect.`、本文記録がvalidなら `Use recover-text <id> to review text recovery.` を案内する。媒体復元を自動で勧めたり実行したりせず、利用者がrecordsと確認画面で選ぶ。保持数上限で新IDを作れなければ失敗行の後に `Recovery records full. Review records before forgetting an ID.` を出す。部分削除では `Deletion incomplete. Review records before retrying.` を追加し、元のIDを `Recovery ID: <id>` で示す。

recover-disk実行後の新IDについて、beforeが正常なら `Before record: current disk before restore.`、実行前媒体欠落でbeforeを省略したことを確認できたら `Before record: missing (disk was absent).`、確認できなければ `Before record: unknown.` を出す。成功時には `Current text was kept. A later save updates the restored disk.` も出す。元の復元元IDと、新IDが表す実行直前の退避を混同しない。

2026-12-06改訂では、後始末残りはID内の一時記録に加え、同IDの生一時媒体`.vm-disk-<id>.tmp`も含む。save/recover-diskの失敗7/確定不明8でも、先に保存した主結果を保ったままMETAのbit1で残置を補足し、残っていれば`Cleanup pending.`、照会に失敗すれば`Cleanup status unavailable.`を追加する。失敗7では作成者の後始末を試みるが、8では生一時媒体を自動削除しない。補足成功で主結果を成功へ変更しない。実際の生一時媒体の後始末/除去と同期はhost規約に従う。

##### recordsと現在媒体の照合

recordsは `Recovery records:` を出し、LIST_NEXTのID辞書順で各IDを次の2行として表示する。正常末尾まで列挙できたら `Records listed.`、0件ならその前に `None.` を出す。途中で列挙が失敗したら `Records failed.` として終了し、既に出した行を完全な一覧として扱わない。

```text
<id> name=<name> text=<state> before=<state> after=<state>
disk=<match> cleanup=<cleanup> partial=<partial> names=<names>
```

- nameはT2の正常body→before→after順の代表名。取得できなければunknown。種類間の名が異なる場合はnames=differentを併記し、代表名を全記録の名前と見なさない。
- stateは `missing` / `valid` / `invalid` / `temporary` / `unknown`。validはP2の記録形式/CRCが正常という意味で、本文のLF/行数や媒体のFSの検査済みとはしない。完成名と一時名が両方あれば完成名の検査結果を表示する。
- matchはINSPECTの正常な補助0〜5に対応して `before` / `after` / `both` / `different` / `missing` / `size-invalid`。正常なbefore/afterがない、照合失敗、未確認なら `unavailable`。個別照合の失敗ではその行をunavailableとして列挙を続ける。現在のbyte比較で過去の保存成功を再構成しない。
- cleanupは `pending` / `none` / `unknown`。META/LIST_NEXTの104 bit1を使い、ID内の一時記録と同IDの生一時媒体の残置を含む。生一時媒体をtext/before/afterのtemporary状態へ読み替えない。partialは同じVMで部分削除を把握した場合だけ `known`、把握していなければ `unreported`、照会失敗なら `unknown`。unreportedを過去の部分削除がなかったという意味にしない。
- namesは正常記録間の不一致を把握したら `different`、2種類以上の正常記録を検査して不一致なしなら `consistent`、それ以外は `unknown`。

一覧・照合だけではファイル更新や記録削除を開始しない。afterとの一致は現在媒体の比較結果として表示し、`Saved.` 等を後から追加しない。追加のinspectコマンドや最新IDの自動選択は設けない。

##### 確認画面と実行条件

YESなしのrecover-text/recover-disk/forgetは、冒頭に `Confirm: <command> <id>`、続けて上記と同じ記録行で代表名と状態を表示する。確認に必要な検査が成功した場合だけ末尾に `To confirm: <command> <id> YES` を出し、D4-Aの確認種別/IDを保持する。表示だけで本文/媒体/記録を更新しない。実行時には同じ対象と保護条件を再検査する。

| 確認操作 | 追加表示と実行可能条件 |
|---|---|
| recover-text | `Current lines: <n>`、`Text protection: empty` または `backed-up`。0行、またはQ2の退避再検査/現在本文との一致に成功し、選択bodyの全検査/仮行列decodeに成功した場合だけTo confirmを出す。保護不足は操作失敗行と `Back up current text first.`、退避を検査できない場合は `Current text backup unavailable.` を出し確認を保持しない |
| recover-disk | `Scope: whole disk, including other files.`、`Current text will be kept.`、`Current disk: present` / `missing` / `size-invalid`。OPEN_BEFORE・VM側FS検査・INSPECTが全て成功した場合だけこれらを表示し、現媒体が8,192 byteまたは欠落の場合だけTo confirmを出す。presentは長さ確認で、現FS正常の意味にはしない。欠落なら `Current disk backup: skipped (disk missing).`、存在時は `Current disk backup: required.` を併記する |
| forget | `Delete this ID's known records and temporary disk image.`、`Current text and disk will be kept.`。削除対象はID内の既知記録/一時記録と、作業ディレクトリ直下の同ID生一時媒体1個。DELETE_CHECKで全対象の種別/進行中IDの禁止条件を確認できた場合だけTo confirmを出す。DELETE_CHECKの104は0なので、確認画面のcleanup/partial/namesの補助bitはMETA/LIST_NEXTから取得する。読めない代表名はunknownとし、勝手に補完しない |


recover-diskの確認時の失敗表示（2026-12-12改訂規約）: OPEN_BEFOREで復元元の記録を開く操作、
VM側のFS検査（fs_mount）、現媒体の照合（INSPECT）のどれかが失敗した場合は、
冒頭の確認見出しと記録行の後に `Recover disk failed.` を出す。
`Scope:`、`Current text will be kept.`、`Current disk:`、`Current disk backup:`、
`To confirm:` は出さず、確認種別/IDを保持しない。選択viewはRELEASEし、本文/媒体/記録を更新せず入力へ戻る。
これらの追加表示は3つの処理が全て成功した場合に限る。`Current disk: unavailable` は
確認画面の候補に含めない。recordsの `disk=unavailable` は記録一覧の照合状態であり、別の表示である。

代表名が不一致なら `Record names differ.` を追加する。本文復元の実対象名はGET_BODYで取得した名前も `Text name: <name>` として示す。媒体全体の復元はIDとbeforeを対象にし、代表名をbefore記録固有の名前として表示しない。状態を確認できない、復元条件を満たさない場合は操作失敗行を出し、To confirmを出さず旧確認も解除する。

##### 次の入力への復帰とhelp

hostの新ID処理権または作業viewを使った操作は、結果と表示に必要なID/状態を確保してから明示的にRELEASEを呼び、記録を残して次のMultiline>へ戻す。YESなし確認で開いた読取りviewも解放し、次のYES実行で開き直して全条件を再検査する。これはhostサービスへの明示呼出しであり、利用者向けに新たなreleaseコマンドを追加しない。失敗や確定不明を成功へ変換せず、自動再保存/巻戻しをしない。具体的な呼出し順と保存先はD5の規約に従う。

helpは既存048/049の行を保持し、quitの案内の前に次の5行を追加する。

```text
records: list recovery records and compare disk
backup name: back up current text
recover-text id [YES]: recover text from record
recover-disk id [YES]: restore disk from before record
forget id [YES]: delete recovery record
```

通常load失敗で同名hostファイルへ戻らず、quit/EOFに自動保存や確認質問を追加しない。確認/通知に出す名前とIDは検査済み出力だけを使い、不正な入力トークンをそのまま表示へ転用しない。表示の全文・順序・unknown/none・部分削除/確定不明・補足照会失敗、再確認と媒体/本文保持を固定byte列で検証する計画とする。D4-A/Bの規約化は実装・検証の完了を意味しない。具体的な呼出し/保持はD5の規約に従い、D6/D7は2026-12-04の確認計画として保持し、実装後の結果は各部分実績と全体実績に分ける。

<a id="d5-recovery-flow"></a>

### D5: 復旧呼出し順・状態保持・CALLI（規約）

2026-12-04の規約（配置は2026-12-11改訂）。D4-A/Bとhost H/C規約に沿う復旧経路と状態保持を定める。D2の領域境界・予約/未使用域、最大CALLI3段、コード/定数末尾の次<=0x5000を保持する。FSだけを0x6000〜0x67FFへ移し、editorの状態配置・スタック保存・ISA/assembler機能は変更しない。以下は経路全体の規約で、全体の収容/SPの実測完了を意味しない。部分実績はD6に分ける。

#### 操作中の状態を置く領域

FSの0x6680〜0x66DFはFSだけのscratchとし、editorの結果/IDを置かない。R0〜R7/flagは呼出しをまたぐ保存先にせず、必要な戻り値を次のCALLI/SYSCALL前に退避する。SYSCALL16がR1〜R7を保持しても、FS/encode/decode/名前部品のscratch契約を優先する。

入力0x5000〜0x507Fは、保存/復旧系コマンドの解析完了後から次のread_lineまで操作中の作業領域へ再利用する。D2の割当てを広げず、編集系insert/replace等ではこの再利用をしない。

| 範囲 | 再利用の内容 |
|---|---|
| 0x5000〜0x501F | 8 wordを順に操作種別/操作結果区分/主処理の戻り値/主処理の失敗段階/記録状態/記録補助/媒体照合/出力有効bitへ使用 |
| 0x5020〜0x503F | 8 wordを順に現在本文encode長/復元候補長/退避本文長/一覧次index/一覧総数/現媒体状態/YES等の解析flag/本文公開済み等の既知状態へ使用 |
| 0x5040〜0x5050 | 選択した既存ID 17 byte。処理中新ID0x59A4とは別に保持 |
| 0x5051〜0x5053 | 入力領域内の余り。操作開始時に0化し、状態保存に使わない |
| 0x5054〜0x5073 | 表示・再呼出し用の検査済み名32 byte |
| 0x5074〜0x507F | 要求準備/コピー等のleaf helper専用3 word。主処理結果や永続IDを置かない |

操作結果区分は未確定/成功/失敗/確定不明/確認成立を区別する。hostの0〜8とFSの0/1を操作種別・経路で区別し、補足照会の戻り値を主処理の値へ上書きしない。有効bitでID/状態/補助/照合/名前が使えるかを判定し、0値を未取得の根拠にしない。主処理段階は当該失敗の情報だけを使い、成功時や新しいhost失敗を伴わないFS拒否は0とする。以前のDETAILを当該操作の失敗へ転用しない。wordはguestのBE表現を使う。

raw入力を再利用する前に、引数数・ID/名前・YESを全て検査し、必要なID/解析flagを0x5080〜0x50BFの作業行へ一時退避する。IDは0x5080〜0x5090、解析用の操作種別/flagは0x5094〜0x509Bへ置く。入力バッファをclearした後に選択ID/制御wordへコピーする。入力中の任意位置から0x5040へ直接コピーせず、長い先頭空白による重なりを避ける。名前はprepare_storage_nameで0x5300へ確保した後に表示用へコピーする。解析不正時はこの作業領域への移行前に拒否する。必要なID/解析flagを入力再利用領域へ移したら、0x5080〜0x50BFを全0に戻し、後続delete等を含む既存編集部品の有効な作業行という前提を保持する。以後の保存/復旧helperはこの作業行を状態保存に使わない。

要求0x5900〜0x597Fは各管理操作の直前にclearしてABI版1/必要fieldだけを設定する。返った新IDは次の要求clear前に0x59A4〜0x59B4へコピーする。既存選択IDは0x5040、本文対応の退避IDは0x5980、確認IDは0x5993へ分ける。0x5991の本文対応flagと0x5992の確認種別を混同せず、追加の復旧状態を0x59B5以降へ置かない。FSの使用域と予約域はD2に従う。

#### 本文保護の比較と仮行列

recover-textの候補はGET_BODYで0x5400へ受け、decode_linesで0x5600〜0x57FF/0x5800の仮行列/行数へ全体検査する。その後Q2の現在本文保護を確認する。現在が非0行なら対応退避IDを再検査してGET_BODYの転送先をFS data scratchの0x6400〜0x65FFへ向け、現在本文のencode結果0x5400と実長/全byteを比較する。この比較中はFS部品を呼ばず、復元候補の仮行列/仮行数を変更しない。

GET_BODY失敗/退避不一致/候補decode失敗ではcommit_linesを呼ばない。YESなし確認では全条件が成功してもcommitしない。YES実行でだけ、検査済み候補をcommitして本文対応flagを無効化する。現在0行は退避照合を省略するが、空行1行は省略しない。通常loadにはQ2の退避必須条件を追加しない。

#### mainからの操作経路

各段階はmain内の分岐/JUMPで進め、FS全体を包む追加CALLI frameを作らない。引数/確認拒否は管理入口を呼ばず、Q/P規約に反する途中続行をしない。

| 操作 | 呼出し順と結果・保持 |
|---|---|
| save | 名前準備→encode→CREATE_ID→PUT_BODY→BEGIN_SAVE→mainから直接fs_put→成功時だけCOMMIT_SAVE。主処理結果を退避→META等で補足→RELEASE→D4-B通知。fs_put失敗ではCOMMITしない。本文/行数と本文退避ID対応を保持 |
| backup | 名前準備/encode→CREATE_ID→PUT_BODY→主処理結果退避→補足→RELEASE。本文公開の結果0でだけ、新IDを本文対応退避IDへコピーしflagを有効化。失敗/確定不明では既存対応を保持 |
| load | 名前準備→mainから直接fs_get→成功時だけdecode→成功時だけcommit。R0=0/R2実長を直ちに使い、失敗時にdecode/commitしない。成功時だけ本文対応flagを無効化 |
| recover-text確認/実行 | 選択bodyのGET/decode→上記のQ2照合。確認は表示後に確認種別/IDを設定、YES実行では開始前に旧確認を解除し、GET/decode/照合を全てやり直してcommit。原記録/退避記録を保持 |
| recover-disk確認 | META等で対象表示情報を取得→OPEN_BEFORE→mainから直接fs_mountで復元元FS全体検査→INSPECTで現媒体状態を再確認→結果を退避してRELEASE→条件成功時だけ確認種別/IDを設定・表示 |
| recover-disk YES | 旧確認を解除しOPEN_BEFORE/FS全検査/現媒体確認を再実行→CREATE_ID（新IDを専用領域へ退避）→BEGIN_RESTORE→COMMIT_RESTORE→主処理結果退避→補足→RELEASE→通知。復元元ID/新IDを分け、本文/行数/本文退避ID対応を保持 |
| forget確認/実行 | META/DELETE_CHECKで対象と禁止条件を確認。YESは旧確認を解除して再検査し、DELETE直前に対象IDが本文対応退避IDならそのflagを無効化→DELETE→主処理結果退避→必要な補足と通知。解析/確認拒否だけでは本文対応を無効化しない |
| records | 次index=0からLIST_NEXT。結果0のID/名前/状態/補助/次indexを退避→必要なINSPECT→該当行を表示して次へ。末尾2で終了。最大64 IDと末尾確認までで、全一覧をguestへ蓄積しない |

成功したinsert/replace/deleteも本文対応flagを無効化する。help/show/records/通常saveと本文が変わらなかった失敗では対応を保持する。host新ID処理権/viewを取得した後の全終了分岐をRELEASEへ集め、主処理結果・表示用ID/状態を保持したまま次の入力へ戻す。確認用viewも残さず、YES時に再取得する。確認種別/IDと本文対応IDはRELEASEで消さない。処理中新IDは通知完了後に無効化し、次の操作で古いIDを出さない。

#### CALLIとhelper境界

| 経路/部品 | 条件 |
|---|---|
| main→fs_put/get→fs_mount→validate_header/directory | 最大3段。FSを呼ぶ制御はmainに置き、管理要求準備helperからFSを呼ばない |
| main→fs_mount→各validator | 復元元検査は最大2段。管理SYSCALL16をCALLIの戻り先として扱わない |
| encode/decode/commit、ID/byteコピー、要求clear/ABI版設定、退避本文比較 | leafとし、追加CALLIなし。helper間で必要な値は上記領域へ退避 |
| 表示/確認画面 | mainから直接leafを順に呼ぶ。表示helperからFS/管理制御へ入らない。既存print_row→slot_pairの最大2段を保持。行数0〜8はeditorのleafで表示し、FSのlist/format/十進表示用予約域0x6620〜0x667Fを使わない |
| read_line | mainから1段。EOFはSYSCALL2で停止し、未復帰1段のSP=0xFFFFCを保持 |

新しいcopy helperは有効範囲・非重なりを呼出側条件とし、src/dst/長さをレジスタで受け、指定範囲だけをコピーする。要求clear helperは0x5900〜0x597FだけをclearしてABI版を設定する。退避比較helperは2つの実長と0x5400/0x6400のbyte列を読むだけで、本文/候補仮行列を変更しない。新helperの全レジスタ/flagはscratchとし、R0の0/1だけを直後に消費する。固定位置の作業wordを使う場合も、上記の用途/寿命を越えて主処理値を上書きしない。

各CALLIのRET後は呼出前のSPへ戻り、mainまで復帰した時点と通常quitはSP=0x100000、実行中の最小SP>=0xFFFF4を条件とする。EOF・HALT・命令エラー等のhost資源後始末はT4/C1に従い、guestの未完操作を続行して片付ける方式にしない。実装後に全CALLI経路・最小SP・RET復帰・使用領域・予約領域保持とコード収容を測定し、不足時に配置や上限を無断変更しない。D5は規約で、D6/D7のケース実装・測定完了を意味しない。

<a id="d6-recovery-tests"></a>

### D6: 部品・接続・復旧検証の確認計画

2026-12-11のD2改訂後の検証では新FS配置と本文保護比較先0x6400を使う。下記の基本・保存・復旧接続の部分実績は改訂前の配置によるもので、移動後の実績ではない。

2026-12-10時点ではmacOSを対象に本計画を実行する。Linux対応・独立ビルド・実I/O検証は保留とし、macOSでの段階完了やeditor/FS部品の検証開始条件には含めない。editorの経路接続・全体検証の条件は保持する。

2026-12-04の確認計画。D4-A/B・D5とhost H/Cの規約へ対応付け、部品から接続、全体、再起動の順に検証する。以下は全体の確認計画であり、部分実績はhostカードの[記録部品](053-recovery-host-services.md#record-core-stage3)・[媒体部品](053-recovery-host-services.md#media-stage4)・[VM接続](053-recovery-host-services.md#vm-stage5)に分ける。計画の表自体を成功結果とはしない。生成物/通常回帰条件はD7の確認計画とし、結果は全体実績と区別する。

#### 検証順とファイル（全体入口名は2026-12-11更新）

| 段階 | 確認対象 | 成果物/完了の境界 |
|---|---|---|
| 1: include/共有FS基盤 | include I/Fの小例・展開/診断/依存、新editor専用の共有FS断片の作成 | 既存includeカードF1〜F3に従う。断片の初版とfs-consoleの該当範囲の一致、公開の4操作と媒体についての052の期待値の保持、fs-console.binの不変を先に確認 |
| 2: host部品/VM入口 | C1〜C6の契約・固定ベクトル・I/O故障 | notes/053-recovery-host-test.c、tools/test-recovery-host.py、make test-recovery-host-partsを予定。hostモードとRECOVERY_VM_TESTモードで同じABIベクトルを実行 |
| 3: editor/FS部品 | 共有展開した実命令から編集/codec/名前/FSと新helperを検査 | notes/053-disk-editor-test.c、tools/test-disk-editor-parts.py、make test-disk-editor-partsを予定 |
| 4: 経路接続 | save/backup/load/recover/forget/recordsのD5経路を実命令で接続 | 上記部品ハーネスでhost入口/FS/codec/主処理結果・ID保持を照合。部品通過前に全体I/Oだけで合格としない |
| 5: editor全体/再起動 | 入力/出力/確認/復旧/終了とhost故障 | notes/053-disk-multiline-editor-test.c、tools/test-disk-multiline-editor.py、make test-disk-multiline-editor。直接起動/monitor/計測VM/再起動とhost別実I/Oを区別して記録 |

hostのnotes/053-recovery-host-test.cとtools/test-recovery-host.pyは記録基本部品の検証用として作成済みで、記録基本部品の部分検証入口はmake test-recovery-record-parts。2026-12-06に媒体部品用のnotes/053-recovery-media-test.c、tools/test-recovery-media.py、make test-recovery-media-partsを追加した。2026-12-10にmake test-recovery-host-partsとtest-recovery-vmを登録し、RECOVERY_VM_TESTによる同一ベクトルと追加の状態/終了/親子を検証した。Linuxの検証は未実施。2026-12-10、段階3のnotes/053-disk-editor-test.c、tools/test-disk-editor-parts.py、make test-disk-editor-partsを作成した。段階4のsave/backup/loadと復旧・記録管理の1操作接続は下記の部分実績を参照する。段階5の全体I/Oはmake test-disk-multiline-editorへ実装し、[全体実績](#editor-interactive-stage9)に分ける。テスト入口だけを得るために検査対象の分岐や保持契約を変更しない。

<a id="editor-parts-stage6"></a>

#### editor基本部品の実装・検証（2026-12-10）

programs/parts/disk-editor-core.asmにK2由来の編集・表示・入力・名前・codecをD2の配置へ移し、成功した編集とcommitで本文退避の有効flagだけを無効化する。programs/parts/disk-editor-helpers.asmは使用領域の初期化、要求clear/BE版設定、非重複byteコピー、実長だけの退避本文比較、ID/YES解析、確認の設定/消費、入力再利用、行数表示を提供する。配置・文字種・通知文・上限の規約は変更しない。

管理入力の分類はsave/load/records/backup/recover-text/recover-disk/forgetを区別する。prepare_management_inputは構文を全検査してからD5の一時領域を経由し、BE操作番号1〜7を0x5000、YES flagを0x5038、選択IDを0x5040、名前を0x5054へ移す。失敗時はR0=1、成功時は0。確認種別1〜3と操作番号5〜7は別の値である。YESは同じ確認種別/IDに一致した場合だけ受理し、旧確認は拒否時も消費する。YESなし解析の成功だけでは確認を設定しない。host/FSと本文保護の検査成功後にarm_confirmationを呼ぶ接続は後続となる。編集コマンドの分類はできるが、この管理入力入口では処理せず旧確認を解除して拒否する。編集の制御はK2由来の部品を使うmain側へ接続する。

編集226・変換/名前569の既存ベクトルは入力と期待を保持し、読み込む展開ソースとD2のアドレスだけを対応させた。追加636ケースでは全seed範囲、範囲外/予約領域、RET復帰とSP、主な解析結果を照合した。部品ハーネスはFS/host用syscallとPUSH/POPを拒否する。これらは経路接続や全体I/Oの実績ではない。

部品専用tools/disk-editor-probe.asmはeditor2断片と共有FS3断片を共通展開する。build/disk-editor-probe.binはHALTから始まる配置確認用で10,113 byte（2,290命令・39文字列948 byte・align 5 byte、433ラベル）。対話型editorの生成物ではない。独立ソースビルドで同じ1,431ケースとprobe全byte一致、5断片の依存再生成を確認した。新editor全体の収容、直接/monitor操作、復旧の接続はこの基本部品の実績に含めない。save/backup/loadは下記の接続検証に分ける。実行方法は[programs/README](../../programs/README.md#disk-editor-parts)、部品の契約とテストの読み方は[解説](../test-code-explanations/053-disk-editor-parts.md)を参照する。

<a id="editor-storage-stage7"></a>

#### save・backup・loadの接続実績（2026-12-11）

D3/D5のmain段制御をprograms/parts/disk-editor-storage.asmへ実装した。saveは本文記録→保存view上のfs_put→COMMIT、backupは本文公開成功時だけ退避対応を更新し、loadはget/decode成功後だけcommitする。主結果/新IDをMETA・RELEASEより先に保持し、本文・媒体・記録・通知と資源解放を経路ごとに検証した。規約そのものの変更は無い。

通常/独立ソースビルドで各169ケース（試験境界160、通常OS境界9）が通過した。接続用tools/disk-editor-storage-probe.asmのbinは12,229 byte（2,737命令・58文字列1,273 byte・align 8 byte・505ラベル）。全byte一致、最大CALLI3段、最小SP=0xFFFF4と復帰PC/SP、予約領域保持を確認した。本文の0/空行/最大長、名前省略/拒否、FS満杯の新規保存/同名上書き・先頭/末尾slot・同名hostファイル保持・形式不正、本文公開/媒体置換の前後、META失敗、ゼロID・保持数上限と退避flagを照合した。

storage_matches_commandは入力を変更せず操作名を照合し、各分岐から管理入力を解析する。失敗後に使う戻り値はR0の0/1だけとし、R7を操作の識別に使わない。各STBの実行前とSYSCALL前後に段階別の書込み許可を検査した。入力解析、encode、decode、検査後のcommit、FS、host要求、main制御を区別し、失敗したhelperのR1〜R7/flagを試験側で破壊して契約外依存を検査した。

これはsave/backup/loadを1操作ずつ確認する接続probeで、対話型editorの全体生成物ではない。復旧・記録管理の経路は次節の別probeで検証する。全体I/O/再起動と全体収容は同日の[全体実績](#editor-interactive-stage9)を参照。基本部品1,431ケースと接続169ケースは別の台帳とする。[手順](../../programs/README.md#disk-editor-storage)と[解説](../test-code-explanations/053-disk-editor-storage.md)を参照する。

<a id="editor-recovery-stage8"></a>

#### 復旧・記録管理の接続実績（2026-12-11）

D4/D5のrecords/recover-text/recover-disk/forgetをprograms/parts/disk-editor-recovery.asmへ実装した。本文候補を仮行列へdecodeしてから現在本文の退避対応を再検査し、YES時だけcommitする。媒体復元は確認時もYES時もOPEN_BEFORE/FS全検査/現媒体照合を行い、別の新IDへ実行直前媒体を退避する。確認用viewと、確定不明を含むDELETE後の状態は明示RELEASEする。主結果と補足照会を分離し、規約の変更は無い。

通常/独立ソースビルドで各248ケース（試験境界239、通常OS境界9）が通過した。接続probeは16,305 byte、3,509命令、107文字列2,264 byte、整列5 byte、649ラベル、末尾の次0x3fb1、最小SP=0xFFFF4。

全64通りの記録状態、64 IDと一覧末尾、確認メモリ保存後の外部記録変更、空行/最大本文の保護、欠落媒体の復元、部分削除とID削除後の確定不明、主結果3区分それぞれの補足META失敗を検証した。通常/独立binと再アセンブルの全byte一致、6断片の依存再生成、段階別変更領域・予約領域保持・RET復帰と資源解放を確認した。

tools/disk-editor-recovery-probe.asmは復旧・記録管理の1操作専用で、保存接続や対話型editorを統合した全体binではない。第7回との対話統合・再起動検証は同日の全体実績を参照。同日、両断片を含む組立測定では18,417 byteで旧上限16,384 byteを2,033 byte超え、旧配置での収容未達を確認した（[D2の部分測定](#d2-combined-capacity-2026-12-11)）。旧上限に対する単独probeの余裕79 byteでは統合できない。[手順](../../programs/README.md#disk-editor-recovery)と[解説](../test-code-explanations/053-disk-editor-recovery.md)を参照する。

<a id="editor-relocation-2026-12-11"></a>

#### FS新配置と両接続入りprobeの実測（2026-12-11）

新editor専用FSの112か所の絶対番地を+0x2000移し、GET_BODYの本文保護比較先とcompare_backupの読取り先を0x6400へ対応させた。FSのその他の命令・文字列、editorの配置・通知、host ABI、旧049/051/052のasm/binは保持する。

新配置で共有FS5,445、editor基本1,431、保存接続169、復旧接続248ケースを通常/独立ソースビルドで確認した。さらにtools/disk-editor-combined-probe.asmに保存・復旧・基本2・共有FS3の7断片を各1回含め、同じ保存169・復旧248ケースを両接続入りbinで確認した。これは1操作ごとのprobeで、連続対話や再起動を検証した結果ではない。

両接続入りprobeは3,971命令15,884 byte＋126文字列2,589 byte＋整列8 byte＝18,481 byte、721ラベル、末尾の次0x4831。上限20,480 byteまで1,999 byteで、入口は入力を変更しないmatcherによる振分けと終了先の18命令72 byteである。旧測定入口のHALT 2命令との差64 byteを含む。単独probeのサイズは基本10,113、保存12,229、復旧16,305 byteであるが、番地参照が変わるため旧binと同一ではない。

両接続入りprobeでも最小SP=0xFFFF4、各RETのPC/SP復帰、本文・媒体全8,192 byte・記録・固定stdout・主結果・解放を照合した。コード/定数全byte（旧FS/旧GET_BODY先0x4400を含む）、新FS予約域0x6620〜0x667F/0x66E0〜0x67FF、editor予約域を保持する。通常再組立と独立ビルドの5 probe全byte一致、両接続入りprobeの7断片依存再生成を確認した。この配置移動の部分実績だけをL4全体の完了とは扱わない。対話用main込みの収容・全体動作・SPは同日の[全体実績](#editor-interactive-stage9)を参照。[検証手順](../../programs/README.md#disk-editor-combined)を参照する。

#### 既存ベクトルとの対応

既存完了記録の参考件数はK1部品226、K2変換569（encode16/decode19/commit4/名前準備18/文字検査512）、052新部品3,780、051由来の旧部品2,223、K2入出力377（編集由来280/保存関連97）。これは過去の基準であり、新editorで実行済みの件数でも現在の再集計結果でもない。

- include F2どおりassemblerと同じ共通展開結果から部品を抽出し、実装/テストで異なるFSやcodecを使わない。K2由来の配置だけD2へ対応させ、期待値は製品処理から作らない。
- 048/049の編集/codec/名前の既存条件、本文/行数/メモリ/レジスタ/SP保持は引き継ぐ。新helperの引数/結果/変更領域をD5に対応付け、従来の0x5801以降全域保持という期待をそのまま使わない。
- 052のput/get/removeとvalidator/mountは旧ABI/故障条件を維持し、移植した関数とケース名を台帳へ記す。新editorに含まないlist/format等を実行したとはせず、旧051/052回帰で保持する。
- 新editorのI/OはK2の各入力ケースへ対応付ける。編集本文の期待は保持し、help追加/復旧ID表示/新しい保存先・失敗保証に関係するstdout/ファイル期待だけを確定仕様に基づいて変更する。旧ケース名/期待/新期待/変更理由を1行ずつ記録し、保存関連97件を理由なく削除/skipしない。旧K1/K2そのもののテストは改変・緩和せず回帰として維持する。

#### FS単体と新editorの媒体期待

| 実行対象 | 書込途中失敗の期待 |
|---|---|
| 旧052単体・PLAINのFS部品 | 052の直接ブロック書込み規約を維持。data/directoryの途中更新があり得るため、各失敗位置に対応する期待byte列を使う |
| 保存view上のFS部品 | FS更新が作業コピー内だけに作用し、形式/満杯等の失敗でも実disk.imgと他IDを全byte保持することを確認。FAILED後の確認のため製品のブロック拒否を解除せず、試験側の資源スナップショット/実ファイルで照合 |
| 新editorのsave/recover-disk | 実媒体置換前失敗は全byte保持。公開/置換試行後の確定不明はC4/C5の結果8と記録/view保持・明示解放へ対応させ、無条件に旧媒体または新媒体と決めない |

選択中14/15はhostメモリ上の転送として、範囲/ブロック番号の異常とFAILED遷移をhost部品/VM入口から検査する。OS read/writeの故障注入は実APIを使う段階と旧PLAIN経路へ対応付け、各ケースの実際の到達箇所を記録する。

独立した既知媒体と期待列で、対象名の変更だけでなくheader/directory/data・対象外slotを含む8,192 byte全体を比較する。新経路の実媒体保持と、旧FS単体の非atomicな書込みを混同しない。

#### 新規ケース群

| 群 | 固定条件/経路 | 必須の照合 |
|---|---|---|
| 入力/確認 | D4-Aの引数/ID/YES、半角空白・タブ、127/128 byte、NUL/途中EOF、別入力/空行/失敗を挟む確認 | 拒否時I/Oなし、本文/媒体/記録保持、確認解除。確認成立と実行を混同しない |
| 入力再利用 | 40個の先頭空白を置いたrecover-text ID YES等、引数が入力内の再利用先と重なる入力 | 解析完了前に入力を上書きせず正しいIDで照合。操作後の作業行0化と、直後のdelete/insert/replaceを確認 |
| 本文境界/通常load | 0行/空行/末尾空行、各63 byte×8行、511/512 byte、NUL/CR/最終LFなし/9行/行長超過 | 仮行列の全検査後だけcommit、失敗時の本体/行数保持、転送末尾の古いbyteを無視。通常loadへQ2の退避条件を追加しない |
| 保存接続 | 未初期化/欠落/不正/8191・8193 byte媒体、FS8 slot満杯の新規保存/同名上書き、先頭・末尾slot、同名hostファイルの存在 | 失敗時の本文保持と本文記録、保存前の実媒体全体、明示上書き成功、12/13へのfallbackや自動formatなし |
| 主処理/補足 | save/backup/recover-diskの成功・失敗・確定不明後にMETAが成功/失敗 | 主処理の結果/新IDと後片付け情報を分離。Saved.等を補足失敗で失敗へ変えず、結果8を照合成功で成功へ変えない |
| 本文保護 | 0行、空行1行、退避なし、退避破損/欠落/不一致、同じ本文になる成功編集、失敗編集、通常save/load | Q2の対応有効/無効化、0x6400の退避payload/0x5400の現encode/候補仮行列の寿命を比較。FS呼出しを挟んで照合元を壊さない |
| 確認後の再検査 | 本文/媒体復元・forgetの確認からYESまでに試験fixtureの記録/保護条件を変える | 以前のview/名前だけを信用せず開き直して拒否または再検査。確認だけで退避/削除/媒体更新を始めない |
| 復元/退避 | bodyだけの記録、媒体欠落/FS不正/8191/8193 byte、正常beforeと不正after、現媒体欠落での媒体復元 | 本文救出の独立性、Q5の現媒体退避/別新ID、欠落時のbefore省略、サイズ不正時の媒体保持、元ID/新IDの分離 |
| records/削除 | 複数ID・値0のID、一覧末尾、代表名不明/不一致、INSPECT失敗、部分削除と再確認 | 次index退避、2行表示/unknown/none/unreported、列挙失敗時の終端表示、対象外ID保持、対応IDのDELETE開始時の本文対応flag無効化 |
| 全故障境界 | C6の前段/後段/短い転送/close/同期/確保失敗を各管理操作と各公開種別へ展開 | C4の結果/段階/状態、H2出力有効性、媒体/記録全体、解放回数。実APIを実行した注入を未実行として扱わない |
| 終了/再起動/子 | quit/EOF/命令エラー/monitor復帰/再初期化/子解放、処理中の子拒否、通常の子非共有 | D5のSP/RET、T4/C1の資源後始末、記録保持、起動時0行・対応/確認なし。新VMでrecords→明示復元を検証 |

表示はD4-BのASCII/LF全文・順序で独立した期待を用意し、stdout/stderr/終了コードを比較する。本文/行数/確認状態/退避対応/新ID/全メモリを操作前後で保存し、変更許可領域を段階別に限定する。予約/未使用域0x50C3〜0x50FF、0x5320〜0x53FF、0x5801〜0x58FF、0x59B5〜0x5FFF、0x6800〜0xFFFF3とFS予約域0x6620〜0x667F/0x66E0〜0x67FFの保持を検査する。本文保護比較のGET_BODY転送先と比較読取り先は0x6400〜0x65FFとし、旧転送先0x4400〜0x45FFを含むコード/定数全byteが転送・比較・失敗経路で不変であることを照合する。現本文0x5400と候補仮行列0x5600〜0x57FF/仮行数0x5800の寿命、比較中にFS部品を呼ばない条件も維持する。

正常例は直接起動とmonitor再起動の両方でsave→終了→起動時0行→明示loadを確認する。復旧は保存前・公開前後・置換前後に故障を入れて終了し、新VMで一覧/本文復元/媒体復元を確認する。途中の一時名を完成記録へ昇格させず、復元元と新しい退避記録を保持する。

#### 台帳/件数/実行記録

C6の台帳項目に、旧ケース対応/新しい期待の根拠、host部品/VM入口/計測VM/通常VMの各実行欄を加える。同一論理ケースの複数モード・hostでの実行は別の実行ログとして記録し、論理ケース総数へ重複加算しない。旧テストとの重複も群別に明示し、部品/移植/接続/統合/host別の件数を分ける。実行間にケースを追加したら実行版・名前・内訳を残す。

fixture/注入設定/期待欄は実行前に確定し、実行結果に合わせて期待を緩和しない。各ケースをC6の専用プロセス/一時場所で隔離し、既存disk.imgやhost保存ファイルへ触れない。製品の後始末と試験fixture削除を分けて記録する。D6の経路接続は保存と復旧・記録管理の1操作probeを検証した。全体I/O・再起動復旧は[全体実績](#editor-interactive-stage9)を参照。2026-12-10時点の部品テスト/台帳・件数と実行範囲は、上記のhost各段階およびeditor基本部品の部分実績を参照する。

<a id="d7-artifact-tests"></a>

### D7: 生成物・回帰・実行証拠の確認計画

2026-12-04の確認計画。D6の部品/接続/復旧検証に続き、正本から同じbinを再生成でき、既存サンプルを保持し、新editorが配置と実行条件を満たすことを確認する。以下は実装後の確認条件であり、コマンドの通過・生成物の存在・測定結果を意味しない。

#### 正本・再生成・独立ビルド

- 正本はprograms/disk-multiline-editor.asmとincludeカードF1で定めた共有断片の組。入口だけでなく取込み先の全ファイル、依存、使用したassembler/VM/host部品の版とSHA256を記録する。
- 正本はGit管理のasmとし、small-asmによるasm→binを再生成入口とする。wp内の過去生成スクリプトは履歴資料で、現行asmを上書きする入口にしない。保存側の過去生成結果は現行修正と一致せず、復旧側も保存側matcherの版に依存するためである。生成元の移動・同期・Git追加を要件にしない。
- 通常assemblerで新binを生成し、別の一時出力へ再アセンブルして全byteをcmpする。さらに別の一時場所でtools/small-asm.cとnotes/vm.cをそれぞれ `cc -Wall -Wextra -pedantic` でビルドし、そのassemblerによるbinともcmpする。共有するheader/ソースも記録し、既存の実行ファイルのコピーを独立ビルドとしない。
- 通常ビルド/独立ビルドのVMでD6の全体検査を行い、それぞれ `--self-test` を実行する。macOS/Linuxのhost別確認はC5/C6に従い別欄へ記録し、一方の結果を他方へ流用しない。close(EINTR)後の資源解放の根拠は、2026-12-05に[復旧hostサービスC5](053-recovery-host-services.md#c5-evidence-2026-12-05)で照合した（macOSは資料と動作、Linuxは資料のみ）。2026-12-10時点ではmacOSを対象とし、Linuxでのビルドと実I/Oは保留とする。Linux検証はmacOSでの完了条件には含めず、再開時に別途確認する。
- 共有FS断片の作成と変更では、fs-console.asm/binを開始時に保存し、作業後も全byte一致することを確認する。断片の作成はF1〜F3に従う。旧049/051/052のasm/binは保持する。

#### 収容・命令・領域・スタック

| 検査 | 記録する値と合格条件 |
|---|---|
| bin内訳 | 共通展開した正本の命令数×4、文字列数と終端込みbyte数、align埋めbyte数、bin全長とSHA256。各内訳の和が実ファイル長に一致 |
| 配置 | 命令/定数の末尾の次<=0x5000。全ラベルの定義数<=1024、定義位置/参照解決とD2の各使用・予約領域の非重複を確認 |
| 命令種別 | 展開内容の命令位置を使い、binの対応する4 byteをdecodeしてSYSCALLの集合が1/2/3/14/15/16の部分集合であることを検査。復旧管理入口16の存在を確認し、12/13へのfallbackなし。文字列や即値を命令として走査しない |
| CALLI/RET | 全経路の呼出し図と計測値を照合。最大3段・12 byte、最小SP>=0xFFFF4、各RET後に呼出前のSPへ復帰。main復帰時/通常quitはSP=0x100000。追加PUSH/POPなし |
| 状態保持 | D2/T5とD5の変更許可領域を使い、D6の正常/失敗/復旧/終了ケースで本文・行数・レジスタ・予約領域を照合。EOF等の停止ではguestのRET完了を仮定せずhostの解放を確認 |
| 媒体/記録 | 正常媒体は8192 byte。実媒体・作業コピー・本文/媒体記録を別々に測定し、記録はP2の64 byteヘッダと実payload長/CRCを照合。欠落/不正サイズfixtureはその失敗期待で確認し、正常サイズへ補正しない |

収容・ラベル・CALLIの上限を超えた場合は、配置や上限を無断変更しない。命令/文字列数・binサイズの目標値は先に置かず、実装後の実測値を記録する。

#### 既存回帰の最低ライン

次は既存Makefileにある入口。直近052で確認した組合せを維持し、includeによる変更後も旧テストの期待を緩和しない。

```sh
make test-multiline-storage-parts test-multiline-storage-codecs test-multiline-storage test-multiline-editor-parts \
  test-multiline-editor test-editor-name-transfer-parts test-editor-name-transfer test-named-line-storage-parts \
  test-named-line-storage test-shell-editor-parts all test-shell-editor \
  test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage \
  test-line-copy test-line-editor test-command-split test-command-arguments \
  test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string \
  test test-monitor test-echo-command test-word-command-loop \
  test-asm-echo-command test-block-storage-parts test-block-demo-parts test-block-demo \
  test-disk-directory-parts test-fs-inspect
make test-fixed-slot-filesystem-parts test-fs-console test-fs-console-inherited
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

051由来の複製確認はtest-fs-console-inheritedで保持する。

includeの小例・展開/診断/依存・出力保護の検証はI6/I7/F3に従う。host/VM入口はD6の実績と手順を参照する。editorの入口はmake test-disk-multiline-editorとする。host部品/VM入口→editor部品→経路接続→全体/再起動の順に検証し、旧回帰だけをL4合格としない。

#### 起動入口・既存データ保持・記録

- 新binをMakefileの通常ビルド対象とし、直接起動の入口 `make run-disk-multiline-editor` とhost monitorでの起動・終了後の復帰を確認する。save→終了→再起動時0行→明示loadと、D6の故障後の明示復旧を専用fixtureで実行する。
- 試験はC6の専用プロセス/一時場所を使い、媒体・復旧場所・同名hostファイルを隔離する。開始時の旧049/051 asm/bin、既存disk.img・host保存ファイル・復旧場所の有無/全ファイルSHA256を台帳へ控え、終了後に照合する。052の単一asm/binも保持する。新editor専用の共有断片の番地移動と、旧052の全byte一致を別々に証明する。
- 各実行にコマンド全文・版・終了コード・stdout/stderr生ログ・論理ケースID/件数・モード/hostを残す。新規・移植・旧回帰の件数を分け、未実行・失敗・確定不明を成功へ読み替えない。
- 再生成したbin、通常/独立ビルドのcmp結果、測定表、全CALLI経路/最小SP、媒体/記録照合、既存データ保持を証拠として残す。コード・テスト・生成物変更後は、手順をprograms/README、案内をREADME/manual索引、到達点をROADMAP、再開情報をHANDOFF、実施履歴をWORKLOGへ役割別に反映する。

以上をL4完了条件の確認計画とする。2026-12-11の実装・測定は[全体実績](#editor-interactive-stage9)を参照。

<a id="editor-interactive-stage9"></a>

### 対話用main・全体/再起動の検証（2026-12-11）

programs/disk-multiline-editor.asm/.binは、mainと7共有断片で構成する対話型editor。
通常ビルドと隔離ソースからの独立ビルドで各364論理ケースを確認した。
旧K1入力/編集の移植280、新しい全体/復旧84で、複数モードの実行を件数へ重複加算しない。
全体84の内訳は試験境界36、通常OS境界と製品VMを併用47、実乱数保存と直接/monitor再起動1。
部品1,431・共有FS5,445・保存169・復旧248と両接続169＋248のケースとは別集計とする。

NUL/127・128 byte/途中EOF、本文の空白、連続編集、通常save/load、0行/空行/末尾空行/最大512 byte、
不正load後の本文保持、確認直後のYESと別入力による解除、本文退避対応、一覧/削除、媒体復元を検証した。
本文公開とCOMMITの故障を別々に注入し、成功/失敗/確定不明の通知と全ファイルbyteを照合した。
COMMITの公開前後・置換前後の8ケースでは終了後の新VMからrecords→確認→明示recover-textを行う。さらに同じ8故障状態から、別の新VMで確認→明示recover-diskを行い、元の記録と新しい変更前/後記録を保持して媒体全byteを復元した。
通常OS境界の実乱数saveでは独立した記録ヘッダ/CRCと媒体を検査し、直接起動とmonitor再起動で
起動時0行→明示load→同じ行列の復元、quit後のmonitor復帰を確認した。

全体binは4,146命令×4=16,584 byte＋126文字列2,589 byte＋整列8 byte＝19,181 byte。
742ラベル、末尾の次0x4AED、上限0x5000まで1,299 byte。
通常/独立assemblerと再組立の全byte一致、入口と7断片のMake依存を確認した。
SYSCALL集合は1/2/3/14/15/16で、12/13へのfallbackと追加PUSH/POPはない。

全分岐の両側とCALLI/RETを静的にたどった14,530状態で最大3段を確認した。
計測実行の最小SPは0xFFFF4、各RETでPC/SPが呼出前へ復帰し、command_loop/通常quitは0x100000。
EOFはread_line内で停止しSP=0xFFFFC。コード/定数全byteと予約領域、段階別の書込み、
hostサービス前後の許可領域外メモリ、fd収支と二重dispose後の資源解放を検査した。
159 CALLI地点のうち151を全体セッションで通過した。未通過8地点も静的段数検査に含み、
管理解析内の編集名照合6地点・復旧dispatchの対象外入力1地点はmainの振分け上到達しない。
残る復旧RELEASEの失敗経路1地点は1操作接続検証と区別し、全体で動的網羅したとは扱わない。

[操作・再生成・検証入口](../../programs/README.md#disk-multiline-editor)と
[検証の解説](../test-code-explanations/053-disk-multiline-editor.md)を参照。
macOSを対象とし、Linux対応・実I/O確認は保留する。

<a id="editor-final-verification-2026-12-12"></a>

### 生成物と実行条件の追加確認（2026-12-12）

D7に沿い、正本8ファイルとassembler/VM/hostの依存ソースの版・SHA256、通常/独立ビルドの
各364ケースの台帳・実行ログ、旧回帰8コマンド、再生成一致・8入力のMake依存を照合した。
独立ビルド時のPythonと現行版の差は冒頭docstring第2行のみで、実行部分は同一である。
現在のソースから別出力へ再生成したbinも全byte一致した。
4,146命令・126文字列2,589 byte・整列8 byte・全長19,181 byte、742ラベル、
末尾の次0x4AEDを再測定し、全命令位置のopcodeと分岐先、D2の使用/予約領域の非重複を確認した。
静的14,530状態で最大CALLI3段、命令位置からのSYSCALL集合1/2/3/14/15/16を確認した。

追加の1論理ケースは既存のテスト入口には含まれず、2026-12-12に別途1回だけ行った確認である。
make test-disk-multiline-editorやprograms/READMEの通常手順では実行されない。
全体入口から通常OS境界の計測版と製品VMで実行した。
CRCが正しい64 byteヘッダ＋8,192 byte payloadのbefore記録に不正FS媒体を入れ、
recover-diskのFS検査失敗からrecovery_release_failureのCALLIを通過させた。
本文・実媒体・記録の全byte保持、許可領域外のメモリ保持、各RETのPC/SP、
ループ/通常quitのSP=0x100000、最小SP=0xFFFF4、host view解放を確認した。
失敗時のstdout期待値は現行実装の観測結果を反映したものである。
2026-12-12のD4-B改訂により、OPEN_BEFORE・FS検査・INSPECT失敗時は追加表示を省く規約とした。
この個別ケースで実行確認したのはFS検査失敗だけで、OPEN_BEFORE/INSPECT失敗は実装の分岐を読んで確認した。
改訂後にテストを再実行した実績や、3つ全ての失敗を動的に確認した実績とはしない。
これは[2026-12-11の全体実績](#editor-interactive-stage9)の364ケースへ含めず、別の追加確認として数える。
同実績との動的通過地点の和集合は152/159。残る7地点は管理解析の編集名照合6地点と
復旧dispatchの対象外入力1地点で、mainの振分け上到達しない。全分岐の動的網羅とはしない。
旧049/051/052のasm/binと既存データは開始時と同一で、共有FS作成前の旧052 asm/binとも一致した。
macOSを確認対象とし、Linux対応・実I/O確認は保留する。

## 未決・未測定事項

2026-12-12、recover-disk確認時のOPEN_BEFORE・FS検査・INSPECT失敗時の追加表示省略を
[D4-Bの確認画面](#d4-output-proposal)の規約とし、表示の有無に関する未決を解消した。
個別の実行確認はFS検査失敗だけで、他2つの失敗は実装の読解による確認である。

D2の作業領域を0x5000以降へ移す方針と、個別アドレス割当て・予約範囲は規約とした。
D2は2026-12-11にD先行へ改訂し、FSだけを+0x2000移し、editor作業域を据え置き、コード末尾の次<=0x5000とする。正本はGit管理asm、B/Cは必須工程に含めない。正本・方針・配置の仕様上の未決事項は無い。配置変更と部品・1操作接続の検証は2026-12-11に実施した。対話用main込みの収容・全体動作・SPは[全体実績](#editor-interactive-stage9)で確認した。将来の変更で超過した場合は仕様の判断へ戻す。
D1のinclude方式、I1基本構文・I2のパスの基準位置・I3の展開とラベル共有・I4の毎回展開/循環拒否/深さ16上限・I5の一時ファイル共有/元位置診断/出力保護は規約とし、I6の小さい学習例とI7の検証・明示依存の確認計画は確定。I8は2026-12-05に、新editor専用の共有FS断片を作り、既存fs-consoleはDay 52のまま変更しない方式へ改訂した。循環検出は正規化実体パスを現在の取込み経路内で比較し、hard linkの同一性は判定しない。2026-12-05、includeとラベルの同一行記述は拒否し、最上位入力の相対パスはコマンド実行時の作業ディレクトリから解決する規約とした。詳細は[include仕様](053-small-asm-include.md)を参照する。2026-12-05、入力読込み/展開資源の失敗は終了コード1とし、部分展開で続行せず、指定出力を保護して資源を解放する規約とした。共有FS断片の具体名・初版の範囲はF1の規約とし、テスト読込み方法はF2の共通展開/テスト入口を使う規約とし、作成順序と検証条件はF3の確認計画とする。
D3のload接続・FS引数・本文保持は規約とする。saveの旧直接保存経路は復旧方式へ改訂し、復旧仕様R1の媒体全体単位と保存順序、R2の保存ごとの別記録方式と完成記録の公開手順は規約。R3の本文復元と媒体復元は別の明示操作とする方針を規約とする。R4の媒体作業コピー等をhost、名前検索/FS内配置をVMとする分担は規約。R5の検証条件は確認計画として確定。R6の適用順は確認計画として確定。R3の通知/解析/照合UIはD4-A/Bの規約、R4の操作別契約等は復旧hostカードに従う。復旧経路/保持はD5の規約とし、D6の検証内訳は2026-12-04時点で未実行の確認計画、D7の生成物/回帰条件は2026-12-04に未実行の確認計画とした。R4の[復旧hostサービス](053-recovery-host-services.md)は2026-12-04にH1の正式名/番号を規約とした既存Day 53/L4の補助カードであり、H2の入力/出力契約は2026-12-04に規約とし、H3の状態/所有契約は2026-12-04に規約とし、H4の故障/公開/削除応答は2026-12-04に規約とし、H5は2026-12-04に確認計画とし未実行、H6の部品境界/資源確保は2026-12-04に規約とし、C1の公開関数/所有権は2026-12-04に規約とし、C2の内部構造/処理境界は2026-12-04に規約とし、C3の共通helperは2026-12-04に規約とし、C4の故障対応表は2026-12-04に規約とし、C5のhost API対応は2026-12-04に規約とし、C6の故障注入方式は2026-12-04に規約、固定ケース台帳/照合は未実行の確認計画とし、D4-Aの入力解析/確認解除は2026-12-04に規約とし、D4-Bの操作通知/一覧・照合UIは2026-12-04に規約とし、D5の復旧呼出し順/状態保持/CALLIは2026-12-04に規約とし、D6の部品/接続/復旧検証は2026-12-04時点の確認計画で、実績は各段階と全体実績を参照。R4の[host入口・ABI・状態・対応範囲の詳細](053-disk-editor-recovery.md#host-detail-proposal)のうちT1の管理入口16とVM別接続、T2の管理操作番号・役割と上限、T3の要求領域・結果・保持契約、T4のVM別状態と終了時処理、T5のhost状態と追加配置、T6のhost対応範囲・公開/置換手順・保証境界は規約、T7の仕様具体化の進め方と確認対象は確認計画とする。host記録基本部品の実装・検証は[実装範囲](053-recovery-host-services.md#record-core-stage3)を参照。host媒体部品の実装・部品検証は[2026-12-06の範囲](053-recovery-host-services.md#media-stage4)を参照。VM入口の実績はhostカード、save/backup/load接続の実績は[接続検証](#editor-storage-stage7)を参照。復旧/記録管理の1操作接続は[部分実績](#editor-recovery-stage8)を参照し、新editor全体の実装・検証は[全体実績](#editor-interactive-stage9)を参照する。R3の[復元操作と本文保護の詳細](053-disk-editor-recovery.md#recovery-operations-proposal)のうちQ1の操作名と役割、Q2の本文退避と保護条件、Q3の2段階確認、Q4の本文復元の検査と反映、Q5の媒体復元と失敗時の保護は規約、Q6の確認対象は確認計画とし、実績は復旧接続と全体実績を参照。R2の保管場所と識別子、3記録への分割と形式、保持数と満杯時の動作、明示削除は[詳細P1〜P4](053-disk-editor-recovery.md#record-detail-proposal)の規約とする。P5の公開途中の扱いは規約、検証対象は確認計画とする。公開/同期/置換の基本手順と保証境界はT6の規約に従い、操作ごとの契約・故障注入条件等のhost詳細はT7の確認計画に沿って具体化する。旧K2の作業領域を継承する配置では実装しない。
適用は共通仕様の更新→部品の小さい確認→統合→生成物実行確認→説明/手順文書の順に進む。
新editor全体の件数・命令数・文字列数・binサイズ・全CALLI経路と最小SPは[全体実績](#editor-interactive-stage9)を参照。部分実績はD6の各節に分ける。
2026-12-03時点で新テスト・asm/bin・検証用媒体は未作成で、成功・再アセンブル一致の実測結果はない。

## 対象外

L全体の対象外はDay 50仕様に従い、常駐OS・shell接続・画面編集を追加しない。
