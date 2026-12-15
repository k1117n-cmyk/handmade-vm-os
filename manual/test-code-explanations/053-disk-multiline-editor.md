# Day 53: 対話型FS editorの全体検証

目的は、1操作probeで確認した部品を連続入力へ接続し、保存後の再起動で同じ行列を取り戻せるかを確かめることです。
[実行手順](../../programs/README.md#disk-multiline-editor)と[仕様の実績](../specs/053-disk-multiline-editor.md#editor-interactive-stage9)を参照してください。

## mainの入力と復帰

programs/disk-multiline-editor.asmはinitialize_editorを1回呼び、command_loopでread_lineを呼びます。
NUL/超過は識別前に拒否します。管理操作はraw入力を変更しないmatcherで振り分け、制御断片へJUMPします。
先にsplit_lineで区切りをNULへ変えると、管理解析が名前やYESを読み直せなくなります。
storage_done/recovery_doneはループへ戻り、管理解析自身が確認を消費します。
編集と未知入力では先にclear_confirmationを呼び、K2の解析・編集を行います。
制御断片をCALLIで包まず、FSの最大3段を保ちます。

## 実命令・実hostと独立した期待

notes/053-disk-multiline-editor-test.cは製品vm.cのfetch/decode/executeを使い、入口PC=0から全セッションを実行します。
通常OS境界版と試験用故障差替え版を別々にビルドします。製品VMには故障設定を加えません。
各STBで、最上位helperに応じた入力/解析/編集/encode/decode/commit/FS/読取り専用の許可領域を検査します。
各SYSCALLの前後では、要求と実際に返ったpayload以外の全メモリを比較します。
CALLIごとに復帰PC/SPを積み、RETごとに照合します。ループ境界でhost資源の解放とSP復帰を検査し、
最後に全コード/定数・予約領域保持と二重dispose後の解放を確認します。
管理解析とdecodeの失敗では、R0以外のレジスタ/flagを破壊して契約外依存を検出します。

tools/test-disk-multiline-editor.pyは旧K1の280入力/期待を保持し、helpだけを新コマンド一覧へ対応させます。
旧K1で未知だったsave/loadの2ケースは移植数から除き、新しい全体ケースで意味を検証します。
新規84ケースは固定通知、独立に作った8,192 byte媒体、64 byte記録ヘッダとCRC、全ファイル集合/byteを比較します。
複数モードの同じケースを論理件数へ重複加算しません。初回349ケースに入力/媒体境界7ケース、故障後の媒体復元8ケースを加え、364ケースになりました。
通常OS境界・製品VMを併用する新規47、試験境界36、実乱数保存/直接/monitor再起動1を区別します。

## 全体の収容とスタック

展開した命令位置からbinをdecodeし、命令・文字列・整列の和、ラベル、syscall集合を照合します。
全分岐の両側とCALLI/RETを静的探索し、未通過の失敗側も含め最大3段を確認します。
動的な通過CALLI地点と未通過地点を台帳へ残し、全分岐の動的網羅とは区別します。
全体は4,146命令16,584 byte＋126文字列2,589 byte＋整列8 byte＝19,181 byte、742ラベルです。
計測最小SP=0xFFFF4、通常quit/ループSP=0x100000、EOFはread_line内でSP=0xFFFFCです。

通常と隔離ソースからの独立ビルドで各364ケースを実行し、全体binのcmp、再組立、全8入力のMake依存を照合します。
部品/保存/復旧probeの1431/169/248件と全体364件は別の集計です。Linux対応・実I/O確認は保留です。

## 生成物と失敗経路の追加確認（2026-12-12）

通常/独立の364ケースは上記の実績として保持し、台帳のケース名・順序・実行モード、
呼出しtraceと最小SP、生成物の内訳を項目別に照合しました。
別出力の再生成binは同一で、全命令位置のopcode/分岐先と使用/予約領域の非重複も確認しました。

この追加1ケースは既存のテスト入口には含まれず、2026-12-12に別途1回だけ行った確認です。
make test-disk-multiline-editorやprograms/READMEの通常手順では実行されません。
復旧失敗時の解放を、1操作probeだけでなく全体入口から確認しました。
before記録のヘッダ・長さ・CRCは正しく、payloadだけをFSとして不正にします。
recover-diskは記録を開いた後にfs_mountで失敗し、recovery_release_failureからviewを解放して
入力ループへ戻ります。計測版と製品VMのstdout、本文、媒体、記録の全byteを比較しました。
stdoutの期待値は現行実装の観測結果を反映したものです。
2026-12-12改訂の[確認画面の規約](../specs/053-disk-multiline-editor.md#d4-output-proposal)では、
OPEN_BEFORE・FS検査・INSPECTのどれかが失敗したら、確認見出しと記録行の後に失敗行だけを出します。
Scope以下の追加表示とTo confirmは出さず、確認状態も残しません。確認画面のCurrent diskにはunavailableを含めません。
この1ケースで実行確認した失敗はFS検査だけです。OPEN_BEFOREとINSPECTの失敗は実装の分岐を読んだ確認で、
追加の実行や改訂後のテスト再実行はしていません。
計測版では各RETのPC/SP、コード/予約領域保持、ループでのview解放、終了後の資源解放も検査しました。
最小SP=0xFFFF4、通常quit/ループSP=0x100000でした。

この1ケースは364ケースとは別集計です。通過CALLI地点は既存実績との和集合で152/159となり、
残る7地点はmainから到達しない管理解析の編集名照合6地点と復旧dispatchの対象外入力1地点です。
静的探索による最大3段の確認と、全分岐の動的網羅は区別します。
