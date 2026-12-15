# Day 53関連: editor基本部品の検証

FSと復旧hostを接続する前に、編集本文・入力・確認状態をそれぞれ検査します。[仕様](../specs/053-disk-multiline-editor.md#editor-parts-stage6)と[実行手順](../../programs/README.md#disk-editor-parts)を参照してください。対話型editorの起動や保存操作は、この部品検証には含みません。

## 実行するソース

programs/parts/disk-editor-core.asmは、K2の編集・表示・入力・名前・encode/decode/commitをD2へ移したものです。成功したedit_lineとcommit_linesは、本文に対応する退避IDの有効flag（0x5991）を0にします。本文が以前と同じになる成功編集でも無効化し、失敗編集では保持します。ID本体や確認種別をこのflagと混同しません。

programs/parts/disk-editor-helpers.asmは、初期化・要求準備・コピー・本文比較・入力解析・確認状態・入力再利用・行数表示を実装します。tools/disk-editor-probe.asmからeditor2断片と共有FS3断片を取り込み、assemblerと同じsmall-asm-source.hによる共通展開結果を検査に使います。共有FSの公開操作・媒体の既存ベクトルは、従来のtest-shared-filesystem-parts.pyで検証します。editorからFSへ保存を接続した実績とは区別します。

## 既存の期待値を移す

| 出典 | ケース | 対応 |
|---|---:|---|
| tools/test-multiline-parts.py | 226 | slot、作業行、insert/replace/deleteの本文・行数・レジスタ |
| tools/test-multiline-codecs.py | 569 | encode16、decode19、commit4、名前18、文字検査512 |
| tools/test-disk-editor-parts.pyの追加群 | 636 | 初期化、要求、コピー、比較、ID/YES、確認消費、入力再利用、入力境界、管理入力、退避flag |

既存2スクリプトは編集しません。新テストがその実ファイルを読み、ソース読込み先を共通展開結果へ変更し、旧0x1FFF〜0x2801のアドレス定数だけを0x3000移します。入力・件数・期待byte列・レジスタ期待・失敗時に変更可能な仮領域はそのまま使います。抽出binのサイズ検査はD2の新上限0x5000以内へ対応させます。新しい本文退避flagは旧seed範囲の外なので、追加群で成功/失敗を明示的に検査します。

台帳build/disk-editor-cases.jsonは旧ケース名と出典を保持し、追加群とは分けます。旧I/O377件を新editorへ移植したとは扱いません。その旧テスト自身は回帰として残します。save/backup/loadの経路は後掲の接続検証へ分け、新editorの全体I/Oはこの部品検証に含めません。

## helperの入力と変更範囲

以下の新しいleaf helperは全レジスタとflagをscratchとし、R0の0/1を直後に使います。

| helper | 呼出し側の条件・入力 | 動作 |
|---|---|---|
| initialize_editor | 起動時 | D2の使用領域だけ0化。予約領域は保持 |
| clear_request | 追加引数なし | 0x5900〜0x597Fだけclearし、先頭4 byteへBEの版1を設定 |
| copy_bytes | R1=src、R2=dst、R3=長さ。有効・非重複範囲 | 指定byte数だけコピー。0 byteも可 |
| compare_backup | R1/R2=現在/退避の実長、各0〜512 | 長さと0x5400/0x6400の実長分を比較。仮行列・本文・入力を変更しない |
| parse_recovery_arguments | R6=入力内の引数、R7=確認種別1〜3 | ID16桁と任意のYESを全検査後、0x5080へID、0x5094へBE種別、0x5098へBE YES flagを置く |
| arm_confirmation | R1=種別1〜3、R2=検査済み17 byte ID | 確認種別とIDを保持。host/本文/媒体の確認条件は呼出し側の責任 |
| consume_confirmation | R1=種別、R2=検査済みID、R3=YES flag | 同種別・同ID・YES=1でだけ0。結果にかかわらず旧確認を解除 |
| clear_confirmation | 追加引数なし | 0x5992〜0x59A3だけ0化。本文退避ID/flagを保持 |
| begin_operation | 全検査済みでworkへ退避済み | 入力をclear後、操作/YES/ID/準備済み名をD5の状態域へ移し、work64 byteを0化 |
| print_line_count | 本体行数0〜8 | 1桁のASCIIを出力。FSの予約領域を使わない |

prepare_required_nameは名前省略を拒否し、明示名には既存prepare_storage_nameの検査を使います。save/loadの省略時だけlines.txtを補います。

classify_commandは完全な入力のNUL/超過flagを確認してから、コマンドを分類します。prepare_management_inputはその分類、名前/ID/引数数、直前確認の消費、入力再利用をつなぎます。成功時の操作番号はsave=1、load=2、records=3、backup=4、recover-text=5、recover-disk=6、forget=7で、0x5000へBEで置きます。YES flagは0x5038です。確認種別1〜3は別の値です。

この入口はhostやFSを呼びません。YESなしの構文が正しくても確認を成立させず、後続の検査が成功した呼出し側だけがarm_confirmationを呼びます。編集コマンドは管理入力入口の処理対象外として旧確認を消費します。編集・表示のmain側への接続は別に行います。

## メモリとスタックを照合する

notes/053-disk-editor-test.cはvm.cの実fetch/decode/executeを使います。2026-12-11の新配置では追加群は0x5000〜0x67FFをseedし、Python側の独立した期待byte列と全体比較します。C側はそれに加え、コード・定数・全予約/未使用域を含むメモリ末尾までの不変を検査します。実行可能なsyscallを0〜3に制限し、FS/host I/Oを行わないことを検査します。PUSH/POPも拒否します。

長い先頭空白のID入力は、入力内の移動先へ直接コピーせず、一度workへ退避してから入力をclearします。追加群は0/40/80/90個の先頭空白と、管理入力の40個の先頭空白を確認します。workは操作準備後に全0へ戻します。

RETごとにSPが4 byte戻ることを確認します。通常復帰はSP=0x100000、途中EOFはread_lineの戻り先1段が残る0xFFFFCです。追加群で観測した最小SPは0xFFFF4です。最大3段の例はmain→prepare_management_input→classify_command→compare_command、およびmain→prepare_management_input→prepare_storage_name→storage_name_characterです。コピー・比較・要求clearの内部にCALLIを加えていません。

## probeと検証の境界

2026-12-10のprobeは2,290命令9,160 byte、39文字列948 byte、align 5 byteの計10,113 byte、433ラベルです。先頭のHALT1命令を含み、対話型editor全体のサイズではありません。独立ソースビルドで同じ1,431ケース、probe全byte一致、5断片変更による再生成と2回目のmakeで再生成しないことを確認しました。

save/backup/loadのFS・host接続、復旧確認画面と再検査、recordsの表示、直接/monitor操作、全体生成物の収容はこの基本部品検証には含みません。部品で観測したSPやprobeのサイズを全体の成功実績へ流用しません。

## save・backup・loadの接続検証との関係

2026-12-11、基本部品の後段として[接続検証](053-disk-editor-storage.md)を追加しました。この文書の1,431ケースと接続169ケースは別の台帳です。上記の基本部品ハーネスは引き続きhost/FSを呼ばず、接続ハーネスがmain段の制御と本番のVM/FS/hostを検証します。対話型editor全体や復旧/管理コマンドの接続とは区別します。

2026-12-11、新配置でも同じ1,431ケースを通常/独立ビルドで確認しました。compare_backupは新FS data 0x6400の実長だけを比較し、候補の仮行列を保持します。基本probeは10,113 byteのままですが、番地変更前のbinとは区別し、新ソースの通常/独立再組立を照合します。
