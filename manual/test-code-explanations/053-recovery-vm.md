# Day 53関連: 復旧サービスとVMの接続検証

SYSCALL 16から管理サービスを呼び、同じVMの14/15を選択中の媒体コピーへ接続します。PLAINでは従来のdisk.imgを読み書きします。[仕様](../specs/053-recovery-host-services.md#vm-stage5)と[実行手順](../../programs/README.md#recovery-vm-parts)を基準に、管理処理とVMのCPU状態保持、終了時の資源解放を別々に確認します。

## 同じABIベクトルをVMへ通す

notes/053-recovery-host-test.cとnotes/053-recovery-media-test.cをRECOVERY_VM_TEST付きで組み立てます。要求・fixture・期待byte列・故障位置は既存Pythonと同じです。notes/053-recovery-vm-entry.hは実際のvm.cを取り込み、命令をfetch/decode/executeへ渡し、R1〜R7・SP・zero flag・running・is_child・fetch後PCを検査します。命令置場はサービスを呼ぶ前に戻し、メモリ末尾や先頭を使う要求の期待値を変えません。

| ベクトル | ケース | driver呼出し | VM命令による部分 |
|---|---:|---:|---|
| 記録 | 396 | 458 | 管理293回。記録ルート301のうち8回は旧内部ルートの非対応判定。要求検査46・状態判定110・再初期化1は直接の部品検査 |
| 媒体 | 516 | 1,250 | 管理1,125回。編集モード47回は各16回のSYSCALL 15（計752回）で更新 |

媒体のread helper23・replace helper47・再初期化8回は直接の部品検査です。driver呼出し数をすべてVM命令実行数として扱いません。VMモードでもguest全メモリとhost全ファイル、original/editedの両コピーを既存の独立した期待値へ照合します。記録ヘッダとCRCの期待値はPythonのstruct/zlibから作り、製品の生成関数は使いません。

## 状態別のブロック転送

notes/053-recovery-vm-test.cとtools/test-recovery-vm.pyのブロック群は、7状態×read/write×7条件の98ケースです。同じ条件をC1の部品入口と実VMへ通します。条件は通常アドレス、末尾の有効512 byte、先頭、末尾を1 byte超える領域、UINT32_MAX、block16、最大のblock番号です。

SAVE_VIEWのwriteはeditedだけを更新し、originalと実媒体を保持します。BEFORE_VIEW/RESTORE_READYはreadのみ、RECORDING/FAILED/UNCERTAINは両方拒否します。選択中の失敗では段階5/6、FAILEDまたは既存UNCERTAINを確認し、COMMITの拒否とRELEASE後のPLAIN readも調べます。読込み失敗ではguest全メモリを保持します。コピー転送にはOS I/Oが無いため、OSの短いread/write等は既存のhost部品とPLAINの050回帰で確認します。

## 終了と子VMの非共有

追加VMテスト188ケースは、ブロック98、子起動36、子終了12、親終了42です。故障検出用のI/O差替えビルドと、差替えのない通常OS境界のビルドで同じ188ケースを実行します。

子起動は6/8/11を対象に、所有ID・復元元・view・コピーの保持を分けて拒否し、RELEASE後に通常起動できることを確認します。資源なしのFAILEDという試験状態でも、状態名だけを理由に禁止しないことを確認します。子は実際のローダーで起動し、OPEN_BEFORE後のHALT/EOF/未知命令/RETのstack underflowを検査します。親のguest全メモリとcontextは保持されます。

親の終了は6種類の保持状態とHALT/EOF/未知命令/不正レジスタ/stack underflow/範囲外fetch/停止済みrunの7経路です。状態1〜5は管理入口から準備し、UNCERTAINの終了だけは保持資源を準備して状態を設定します。実際の故障からUNCERTAINへの遷移は媒体VMベクトルで検証します。終了後の制御領域ゼロ化、二度のdispose、dispose後のinit、公開記録保持を確認します。故障検出ビルドでは全ケースで確保残り0・fd残り0・open/close一致を検査します。

## 通常VMの直接起動とmonitor

tools/test-recovery-cli.pyは通常のhandmade-vmを使い、直接起動5ケースとmonitor4ケースを実行します。前のプログラムがOPEN_BEFORE後に終了し、次のプログラムでPLAIN writeが成功することを、stdoutと媒体全8,192 byteで比較します。直接起動では別プロセスで再開し、monitorでは同じプロセスから次のVMを起動します。復旧記録・無関係なhostファイルも全byteで保持されます。

## 検証の境界

2026-12-10、macOSの通常・独立ソースビルドで検証しました。独立ビルドの自己テストと既存33個のbin再生成一致も確認しました。Linuxの独立ビルド・実I/Oは未確認です。2026-12-10時点ではmacOSを対象とし、Linux対応・検証は保留です。新editor・共有FSとの操作経路・全体の収容/SP測定は含みません。これらの部分検証をD6/D7全体の完了とはしません。
