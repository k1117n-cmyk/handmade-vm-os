# Day 52: VM側の名前付きファイル操作を検証する

fs-consoleは、名前検索・保存・取得・削除をVM命令で行い、hostには512 byteの転送だけを依頼します。
[052仕様](../specs/052-fixed-slot-filesystem.md)が規約、[programs/README](../../programs/README.md#day-52-名前付きファイルの保存読み込み削除)が操作・再生成・テストの入口です。

## 同じVM命令を部品から統合へ進める

programs/fs-console.asmが手で編集する正本です。分岐と呼出先をラベルで記述し、small-asmが解決します。
ラベル定義数の上限は1,024で、このソースは464定義を使います。
命令を挿入したらassemblerでbinを再生成できます。
ISA・構文・アドレス幅は変えていません。

部品テストtools/test-fixed-slot-filesystem-parts.pyは、consoleの分岐処理を除いたFS部品の命令列と
文字列定数を取り出し、テスト入口の直後へ配置して各部品をCALLIします。
部品は名前付き分岐なので、入口の長さが変わってもassemblerが位置を解決します。
Pythonはfixtureと期待する媒体byte列を作りますが、検索・保存・取得・削除の処理は代行しません。
notes/052-fixed-slot-filesystem-test.cが通常VMのfetch/decode/executeを実行します。

## R2と作業領域を分ける

put/getは保存した長さ・容量をbyte列で退避します。入力は0〜512の範囲なので、等値比較とINCで有限回の分解・復元ができます。
有効メモリポインタも同じ方法で3 byteに分け、scratch wordの残り1 byteは0にします。
removeの任意32bit値にはこの数え上げを適用せず、全呼出し経路でR2を書き換えません。
find_fs_entryは単一のleaf入口で、R0へ一致項目、R3へ最小空きを返し、R2を保持します。
put/getはR3の結果を受け、removeも同じ入口を使います。任意32bitのR2を退避する必要はありません。

複製したvalidate_directoryでは一時レジスタR2をR0へ、fs_mountではR2をR3へ置換しています。
validate_headerは元からR2を使いません。元051の検査・分岐・戻り値は保持します。
名前検査もR2を使わず、mount・両validator・名前検査・検索入口とremoveの成功/各失敗で
0、0xFFFFFFFF、0x12345678、0x80000000を渡します。ハーネスは各命令後のR2が入力値と同じことも検査します。

| scratch | 用途 |
|---|---|
| 0x4680/0x4684 | 転送先・入力名ポインタの4 byte word |
| 0x4688 | put/getの入力R2、4 byte word |
| 0x468C | 選択項目番号のbyte |
| 0x4690/0x4694 | 項目アドレス・get実長の4 byte word |
| 0x4698/0x469C | 操作種別・検索で得た最小空きのbyte |
| 0x46C0/0x46C8 | 最小空き・一致項目のbyte |
| 0x5400/0x5404 | console操作種別のbyte・本文入力位置の4 byte word |

既存051のscratch区分はそのままです。0x46E0以降の予約領域は変更しません。
FS操作はconsole状態を含む呼出側領域を保持し、get成功時だけ実長分の転送先を書きます。

## 新部品3,780ケース

| ケース群 | 件数 | 比較内容 |
|---|---:|---|
| 全実長0〜512×3パターン×put/get | 3,078 | 00〜FF反復・全0・全FF、媒体全8,192 byte、転送先の実長外保持 |
| 名前先頭/後続の各byte文法 | 510 | NUL以外の各255 byte。NULは別途の空/終端ケースで確認 |
| その他の境界・検索・項目・故障・保持 | 192 | 各slotの上書き/削除/再利用、名前長、満杯/穴、容量、padding、R2、I/O故障、再読込 |
| 合計 | 3,780 | 一意なケース名・要求列・R0/R2/SPを生ログに記録 |

putはR0→R1→W(2+i)→W1、getはR0→R1→R(2+i)、removeはR0→R1→W1というblock要求列を比較します。
不正引数ではI/Oなし、欠落/満杯/容量不足ではheaderとdirectoryだけを読みます。
各read/write要求へ故障を注入し、それ以降の要求がないこと、失敗戻り、転送先とR2の保持を確認します。
getは実長0でも全dataを読み、全paddingを検査します。先頭・中間・末尾のpadding不正ではコピーしません。
putは旧padding不正でも全512 byteを上書きします。成功時の他項目・他data・header・予約blockを全byteで比較します。
write失敗時の媒体保持は契約に含めません。注入ハーネスが書く前に失敗するケースの期待byte列と、実hostの部分write保証は区別します。
hostのopen/seek/read/write/close故障は050回帰が検査します。

複製した部品にはtools/test-fs-console-inherited.pyで、既存051の2,223ケースを適用します。
fixtureと期待値はtools/test-disk-directory-parts.pyのものをそのまま使い、対象ソース・観測領域長・052ハーネス引数だけを合わせます。
旧テストは編集しません。元051自身の2,223/77ケースも回帰で別に実行します。

## console統合128ケース

通常VMと計測ハーネスで、全stdout・空stderr・終了コード・全媒体・無関係ファイル・SPを照合します。
同じケースの通常/計測実行、独立ビルドでの再実行は件数へ二重加算しません。
名前/本文/入力の拒否、空本文と空白保持、CRLF/NUL/EOF、全コマンド、満杯と上書き、削除後の再利用を検査します。
getは空行と63 byte＋LFを表示し、0 byte/65 byte以上/内部LF/NUL/CR/末尾LFなしを無部分表示で拒否します。
各操作の要求失敗、17箇所のformat失敗、修復後/破損後の再mountも検査します。
実際の別VMプロセスを起動し直し、新規保存・上書き後の本文復元とmonitor復帰を確認します。
初期化は使い捨て媒体だけで実行します。

## stack・生成物と回帰

2026-12-03の実測は3,054命令12,216 byte＋25文字列587 byte＝12,803 byte、末尾の次0x3203です。
通常/独立ビルドassemblerの再生成結果が全byte一致し、独立ビルドVMでも統合128ケースを実行しました。
名前付きラベルへ戻すだけなら元binと全byte一致することを保存前実物との比較で確認し、検索ABIを変更した後のbinは別に再生成・検証しました。旧fs-inspect.asm/.binは開始時SHA256と一致します。

全CALLIの経路は、main→入力/比較/format/list/名前検査/put/get/remove、
list→mount/十進表示、公開操作→名前検査/mount/検索、mount→両validatorです。
最大3段・12 byte、最小SP=0xFFFF4、quit後SP=0x100000、入力EOF後SP=0xFFFFCを確認しました。
コード・定数・予約scratch・領域外メモリをハーネスが比較し、Pythonが呼出側の期待変更分だけを比較します。
既存回帰・自己テスト・cmp・047/049の独立ビルド確認も通過しました。
EOF以外の故障でVMは停止せず、次のコマンドへ進みます。
EOF/quitは保存を行いません。電源断耐性や並行writerはこの段階の検証対象には含めません。
