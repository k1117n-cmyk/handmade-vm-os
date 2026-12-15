# Day 53関連: save・backup・loadの接続検証

編集本文のLF変換、VM側FS、復旧hostサービスを接続し、1操作の結果を確認する検証です。[仕様D5](../specs/053-disk-multiline-editor.md#d5-recovery-flow)の呼出し順に従います。実行コマンドと台帳の所在は[programs/README](../../programs/README.md#disk-editor-storage)にまとめています。

## 接続する実命令

programs/parts/disk-editor-storage.asmは、mainからJUMPで入る制御断片です。storage_dispatchへ渡すのはsave・backup・loadの完全な入力と、行数0〜8・各行63 byte以内の本体です。storage_doneは取込み先のmainが定義します。FSを包むCALLIを追加せず、fs_put/get→fs_mount→validatorの最大3段を保ちます。

入力を変更しないleafのstorage_matches_commandで操作名を先に照合し、save/load/backupの各分岐からprepare_management_inputを1回だけ呼び、名前の検査と入力領域の再利用を終えてから操作します。split_lineがコマンドの区切りをNULへ変えるため、同じ入力を再分類すると引数を失います。名前を省略したsave/loadはlines.txt、backupは明示名が必要です。不正な名前はhost/FSを呼ばず、その操作の失敗行だけを出します。storage_matches_commandはR1に照合する名前を受け、R0の0=一致/1=不一致だけを返します。他のレジスタ/flagはscratchです。prepare_management_inputが失敗してもR7を読まず、入った分岐に対応する失敗行を出します。

| 操作 | 接続順 | 本文と退避対応 |
|---|---|---|
| save | encode→CREATE_ID→PUT_BODY→BEGIN_SAVE→fs_put→COMMIT_SAVE→META→RELEASE→通知 | 本文・行数・既存の退避ID/flagを保持 |
| backup | encode→CREATE_ID→PUT_BODY→META→RELEASE→通知 | PUT_BODYの結果0でだけ新IDを退避IDへコピーしflagを有効化 |
| load | fs_get→decode→commit→通知 | get/decode成功後だけ本体へ反映し、成功時だけ退避flagを無効化 |

各失敗で後続の更新段階を打ち切ります。fs_putが失敗した場合はCOMMIT_SAVEを呼びません。BEGIN_SAVE成功で過去の失敗情報が消えた後なので、fs_put失敗時にDETAILを読み、FS自身の拒否の段階0と、新しいblock read/write失敗の段階5/6を区別できます。DETAIL照会の結果をFSの主結果へ上書きしません。

## 要求と結果を分けて保持する

要求領域は各サービスの直前に0化し、BEのABI版1と必要fieldだけを設定します。新IDは次の要求clear前に0x59A4へ退避します。CREATE_IDが確定不明でもIDを返した場合は表示し、数値がゼロの16桁IDも有効なIDとして扱います。操作通知後は処理中新IDの先頭NULで無効化します。

D5の入力再利用領域を使い、内部の結果区分はBEの0x5004に0=未確定、1=成功、2=失敗、3=確定不明を置きます。主結果は0x5008、主段階は0x500C、METAの状態・補助は0x5010/0x5014です。0x501Cのbit0は新ID有効、bit1はMETA状態/補助有効を示します。0x5020へencode長、0x503Cへ本文公開の成功を保持します。512 byteの長さもBEで保存し、追加ISAやデータ用PUSH/POPは使いません。

主結果と段階をMETAより先に退避し、補足照会・RELEASE後も先頭の成功/失敗/確定不明を保持します。METAが失敗した場合も、既に結果0で公開できた本文はvalidと表示し、未確認の後片付けだけCleanup status unavailable.とします。PUT_BODYが失敗/確定不明でMETAも失敗した場合は本文状態をunknownとします。公開途中の一時記録、Cleanup pending.、保持数上限、本文復元の案内は仕様D4-Bの固定文字列と照合します。D4-Bの「本文記録がvalidなら」という条件を保存の成否とは独立に適用し、Saved.やText backed up.の後にもUse recover-textの案内を出します。これは利用可能な本文記録を確認するための案内で、Use records to inspect.は確定不明の結果8のときだけ出します。

## 独立した期待値で比較する

tools/disk-editor-storage-probe.asmは上の断片、editor基本2断片、共有FS3断片を共通展開する接続検証用入口です。対話型editorではなく、テストが与える1操作を実行してHALTします。通常VMでの対話起動や再起動検証とは区別します。

notes/053-disk-editor-storage-test.cは本番vm.cのfetch/decode/executeを使います。試験版だけが既存のhost I/O故障差替えを取り込み、指定回のblock失敗を境界で注入します。PLAINでの通常block失敗と、保存view中のFAILED遷移を区別します。製品VM・hostサービス・共有FSの実装は変更しません。

tools/test-disk-editor-storage.pyは、LF列、8,192 byteのFS媒体、64 byteヘッダとCRCを独立に作ります。各ケースを専用プロセス/一時ディレクトリで実行し、本文512 byte・行数、退避ID/flag、確認消費、新IDの無効化、全ファイル集合と全byte、予約領域保持を検査します。各CALLIの復帰PC/SPを積み、RET時に照合します。 mainへ戻った失敗結果R0=1の後は、試験側がR1〜R7とflagを破壊し、契約にない戻り値への依存を検出します。各STBの書込み先を実行前に検査し、SYSCALLの前後では許可範囲外の全メモリを比較します。共通展開から得たCALLI先を基準に、入力解析・encode・decode・commit・fs_put/get・入力照合・main制御・host要求へ段階を分けます。解析段階に本文/転送/FSへの書込みを許さず、decodeは候補行列だけ、commitはget/decode成功後の本文/行数/flagだけを許します。saveは本文/候補/退避対応を保持し、backupの退避ID/flag更新はPUT_BODYの結果0を確認した後だけ許します。hostサービス復帰時のfd収支とRELEASE後の所有資源解放、最後のdisposeの二重実行も検査します。

macOSの通常OS境界版は故障差替えを使わず、hostの実乱数IDで保存・退避・読み込みを行います。IDは形式と個数を確認してから独立した期待ヘッダ/CRCへ組み込みます。ID以外の期待内容を実出力から作りません。

## 測定と検証範囲（2026-12-11）

通常ビルドと隔離したソースからの独立ビルドで各169ケースが通過しました。内訳は試験境界版160、通常OS境界版9です。130ケースで一度通過後、COMMIT/CREATE・ゼロID・実I/Oなど27ケースを加えて157、退避flag無効状態と二重故障6ケースを加えて163としました。その後、満杯時の先頭/末尾slot同名上書き、末尾の空きslotへの新規保存、save/backup/loadの同名hostファイル保持の6ケースを追加して169としました。

0行・空行・末尾空行・8行、255/256/511/512 byte、既存名上書きと別ファイル保持、名前拒否、不正媒体・満杯、get/decode失敗、本文公開/媒体置換の前後、META失敗、主結果とID保持、RELEASEを確認しました。保存成功と媒体置換後の確定不明を区別し、FS失敗後にCOMMITを呼ばないこともtraceで検査します。

接続probeは2,737命令×4=10,948 byte、58文字列1,273 byte、整列8 byte、計12,229 byteです。505ラベル、末尾の次0x2FC5、最小SP=0xFFFF4、終了SP=0x100000を測定しました。通常/独立assemblerと再アセンブルの全byte一致を確認します。6断片すべてがMake依存に含まれます。

recover-text/recover-disk/forget/recordsの経路、対話型editor全体、直接/monitor起動と再起動後復元、全体収容と最終生成物はこの検証の対象に含みません。Linux対応・実I/O検証は保留です。

2026-12-11、FS新配置0x6000〜0x67FFでも同じ169ケースを通常/独立ビルドで確認しました。さらに[両接続入りprobe](../../programs/README.md#disk-editor-combined)でも同じ169ケースを実行し、コード/定数全byteと新FS予約域を保持することを検査します。単独probeは12,229 byteのままですが、旧配置のbinとは区別します。
