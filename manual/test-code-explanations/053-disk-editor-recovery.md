# Day 53関連: 復旧・記録管理の接続検証

本文復元・媒体全体の復元・記録の一覧と削除を、[D4/D5の規約](../specs/053-disk-multiline-editor.md#d5-recovery-flow)どおり本番のVM・FS・hostへ接続します。[実行手順](../../programs/README.md#disk-editor-recovery)から検証できます。

## mainの制御とleaf helper

programs/parts/disk-editor-recovery.asmへはJUMP recovery_dispatchで入ります。取込み側は終了先recovery_doneを定義します。入力0x5000には完全な1コマンド、本文には0〜8行・各63 byte以内の行列を与えます。対話用mainを提供する断片ではありません。

入力を変更しないrecovery_matches_commandでrecords/recover-text/recover-disk/forgetを識別してからprepare_management_inputを1回だけ呼びます。構文拒否ではR0の0/1だけを読み、未契約のR7に依存しません。選択ID/YES/操作番号をD5の固定領域へ移してから要求を作り、作業行は0に戻します。

| 操作 | 接続と保持 |
|---|---|
| records | index 0からLIST_NEXTを繰り返し、ID/名前/状態/補助/次indexを要求clear前に保存。INSPECTの結果で照合欄だけを補い、各IDを2行表示。64 IDと末尾を処理し、列挙失敗ではRecords listed.を出さない |
| recover-text | 選択bodyを0x5400へGETし、仮行列へdecode。現在本文が非0行ならencodeと対応退避IDのGETを行い、0x5400/0x6400の実長・全byteを照合。仮行列を保持し、YES実行で全条件が成立した時だけcommit |
| recover-disk | 毎回OPEN_BEFORE→mainからfs_mount→INSPECT。確認用viewをRELEASEし、YES時は同じ検査をやり直して別の新IDを作り、BEGIN_RESTORE→COMMIT_RESTORE。本文/行数と本文対応退避IDを保持 |
| forget | METAとDELETE_CHECKで表示情報と禁止条件を検査。YES時も再検査し、削除対象が本文対応IDならDELETE直前にflagだけを無効化。結果/部分削除を保存してRELEASEし、確定不明も次の入力へ戻れる状態にする |

選択IDは0x5040、新しい退避IDは0x59A4です。0x5010/0x5014へMETAの状態/補助を保存し、DELETE_CHECKの104=0を表示補助へ転用しません。0x5018はINSPECTの0〜5、照合不能は内部値6とし、unavailableを表示します。0x501CはMETA取得の有効性を表し、補足META失敗後のbefore/cleanupはunknownです。

媒体復元・DELETEの主結果0x5008と段階0x500Cは、補足照会/RELEASEより前に保存します。結果区分0x5004は0=未確定、1=成功、2=失敗、3=確定不明、4=確認成立です。復旧実行前の検査失敗では結果を成功へ変換しません。媒体復元が新ID確保前に失敗した場合も、解析を通過した実行ならRecovery ID: noneとBefore record: unknown.を出します。

要求builder、非重複copy、byte照合、表示はleafです。長さの再構成はrecovery_read_lengthへBE wordのアドレスをR1で渡し、R2で受けます。このhelperをR0=0/1契約と混同しません。FSを制御する追加CALLIを作らず、PUSH/POPでデータを保存しません。

## 実命令と独立した期待値

notes/053-disk-editor-recovery-test.cは、本番vm.cのfetch/decode/executeで共通展開した実命令を実行します。各STBとSYSCALLの前後を検査し、入力解析、encode、候補decode、検査済みcommit、fs_mount、確認設定、読取り専用helper、要求/管理制御の変更許可を分けます。GET_BODYは正常時の実長だけを転送先へ反映でき、それ以外の要求外メモリを保持することも照合します。

R0=0/1だけを返す解析/decode/照合helperが失敗した場合にR1〜R7/flagを破壊します。本文commitには選択bodyのGET/decode成功と、現在0行または退避本文照合成功を要求します。全予約領域、各CALLIの復帰PC/SP、最大3段、終了SP=0x100000、host所有資源・fd/確保収支も検査します。

tools/test-disk-editor-recovery.pyは専用プロセスと一時ディレクトリで固定fixtureを作ります。期待LF列、FS全8,192 byte、記録の64 byteヘッダ/CRC、ASCII/LF通知は製品の応答から作りません。本文512 byteと行数、確認種別/ID、退避ID/flag、作業行、新ID無効化、全ファイル集合と全byteを照合します。

確認後の再検査では、確認操作が返したguestメモリを保存し、次の専用プロセスへ渡します。その間に外部のbody/before/退避記録/削除対象を変え、YESで再検査することを確認します。対話型editorが連続入力する試験や、終了後の自動復旧を検証した意味ではありません。

通常OS境界版は故障差替えを使いません。媒体復元で実乱数が作った新IDは形式/個数を検査し、そのIDだけを期待ヘッダ/CRCへ組み込みます。他のbyteと表示期待は固定です。

## 測定と検証範囲（2026-12-11）

通常/独立ソースビルドで各248ケース（試験境界239、通常OS境界9）が通過した。接続probeは16,305 byte、3,509命令、107文字列2,264 byte、整列5 byte、649ラベル、末尾の次0x3fb1、最小SP=0xFFFF4。

0行/空行/末尾空行/最大8行、511/512 byte、不正LF/CR/NUL/行長、本文保護の欠落/破損/不一致、確認後の外部変更、長い先頭空白、値0の選択ID/新ID、64 IDの一覧を検証しました。記録状態の全64通り、名前不一致、一時媒体、INSPECT失敗と途中列挙失敗、現媒体欠落/サイズ不正/FS不正、復元元FS不正も含みます。

BEGIN/COMMITの短い転送・公開前後・同期・置換前後、主結果が成功/失敗/確定不明の各補足META失敗、部分削除の各位置、ID削除後の同期/close不確定を確認しました。確定不明時の生一時媒体は規約どおり保持し、forgetで選択IDの既知記録と一時媒体だけを削除します。全host API位置の網羅試験とは区別し、host部品の台帳も参照します。

通常/独立ビルドのprobe全byte一致、再アセンブル一致と6断片のMake依存再生成を確認しました。第7回の保存接続169ケースと既存回帰は別の台帳に保持します。

この単独probeは復旧・記録管理だけの接続入口です。旧配置の両断片測定18,417 byteは旧上限16,384 byteを2,033 byte超えました。2026-12-11にFSを新配置へ移し、[両接続入りprobe](../../programs/README.md#disk-editor-combined)で18,481 byteと復旧248ケースを通常/独立ビルドで確認しました。本文保護GET_BODYは0x6400へ転送し、比較と失敗経路でも0x4400を含む全コード/定数を保持します。新FS予約域と各段階の書込み制限を照合します。対話統合、直接/monitor起動、再起動後復旧、最終binと全体SPは未検証です。Linuxの実行・実I/O検証も保留です。
