# Day 50: ブロック入出力と保存内容の照合

[仕様](../specs/050-block-storage.md)に従い、host部品→VM統合→guest leaf→サンプル統合の順で検証した。
操作・再生成・テストの入口は[programs/README](../../programs/README.md#day-50-仮想ディスクのブロック入出力)を参照する。

## host102・VM100・作成部品6ケース

notes/050-block-storage-test.cの同じベクトルを部品直呼出しとBLOCK_VM_TESTの2通りで実行する。
番号0/1/15/16/UINT32_MAX、アドレス0/1/0x5000/0xFFE00/0xFFE01/末尾の次/UINT32_MAX、
欠落と0/8191/8192/8193 byte媒体、open/seek末尾/tell/seek位置/read/write/ferror/close故障を含む。
seek/tell/サイズ不正では転送しないこと、無効引数ではopenしないこと、open成功ごとのclose1回も検査する。
read失敗とwrite成否で全メモリを比較し、VMではfetch後PC/全レジスタ/SP/フラグ/running/is_childを含む構造体全体と比較する。
成功readでは指定512 byte以外を保持し、成功writeでは媒体全8192 byteを独立期待値と比較する。
host102件は通常100件と小さいhost配列2件。VM入口は通常と同じ100件を実行する。
作成部品の故障/既存拒否6件は別集計。初回の混合集計102件から全0/FFのread/write4件を追加して106件となり、
その後、ケースを変更せずhost100/VM98/作成6と出力を分けた。VM版でも再実行するhost配列2件/作成6件をVM入口へ加算しない。
2026-12-02に00〜FFの2反復でread/writeする2件を追加し、現在はhost102/VM100/作成6。
この2件はbyte_pattern=-2、address=0x5000、block=15、正常媒体8192 byteで直接部品とVM入口を検査する。

## 実guest部品38ケース

tools/test-block-parts.pyはblock-demo.asmのBEGIN_BLOCK_PARTSマーカー間をそのまま抽出する。
notes/050-block-demo-test.cが実命令をfetch/executeし、データ領域全byte・境界外保持・SP/最小SPを取り出す。
fill1件、verify7件、compare7件、read_line23件で38件。
パターン全512 byte、255/256境界や末尾の破損、空文字/前方一致/大小文字/非ASCII、
入力0/1/126/127/128/300 byte・CR/LF/NUL・EOFを検査する。
入力/転送領域以外と命令/定数の保持、最大CALLI1段/4 byte、EOF時だけ戻り先が残る規約も直接確認する。

## 統合I/O・作成CLI73ケース

tools/test-block-demo.pyは通常VMと計測ハーネスで同じ操作を実行し、全stdout/空stderr/終了コード、
媒体全byteと無関係ファイルの集合/内容、入力/転送領域、SPを独立期待値で比較する。
計測対象セッションは63件、別プロセス再起動1件、monitor再起動1件、作成CLI8件で計73件。
媒体欠落/全0/保存済み/サイズ不正、破損後のwrite/read、引数/空白/大小文字、超過/NUL拒否後の続行、
途中EOFの非保存、30回の反復、既存ファイル/symlinkの作成拒否を含む。
通常VMとハーネスでの反復や別ビルドでの再実行を件数へ二重加算しない。

## 生成物と操作の確認

block-demo.binは150命令600 byte＋14文字列300 byte＝900 byte、末尾の次0x384<=0x4000。
部品先行確認時のASM全文をそのままサンプルへ統合した。通常/別ビルドassemblerで全900 byte一致。
独立VM/作成ツール/assemblerのビルド、Makefileの通常入口、既存回帰・自己テスト・既存cmpを確認した。
Day 47/49の独立ビルド検証では新依存block-storage.hを隔離環境へコピーする項目だけ追加し、既存期待値を保持した。
読者と同じリポジトリ直下で新規disk.imgへwriteし、別起動readの全文通知を照合。
媒体は8192 byte、指定block以外は全0、block 15は512 byteのパターンと一致した。
