# Day 47: 独立した子へ名前をコピーする

2026-12-01に[Day 47](../specs/047-editor-name-transfer.md)の推奨12項目を承認後、部品→VM統合→サンプル生成・入出力検証の順で実装した。

## 親のポインタと子の名前

親と子は別々の1 MiBメモリを持つため、親のポインタを子のレジスタへ入れるだけでは名前は届かない。
新SYSCALL 11は親R0が示す32 byte領域を検査し、hostの一時配列へ名前をコピーする。
空文字列も許し、それ以外は先頭ASCII英数字・以後英数字と`.`/`_`/`-`、最大31 byteである。
範囲・終端・文法に問題があれば、親メモリを変えず、子の確保もファイルopenも行わず1を返す。

copy_editor_nameは既存のnamed_line_range/named_line_nameを利用する。
成功時は終端以後を含む32 byteをゼロ埋めし、失敗時は出力先も保持する。
load_argument_editorは固定programs/argument-editor.binだけを最大0xB00 byteまでロードする。
4 byte未満、上限超過、open/read/close/末尾確認の失敗を拒否する。旧6/8の上限1 MiBは保持した。

部品確認ではnotes/047-editor-name-transfer-test.cを単独で実行し、ロード16・名前88ケースを確認した。
名前88は空・長さ・アドレス境界等12、容量0〜31の32、文字種22×先頭/後続の44である。
ロードには既存run-child/editorの固定パスと1 MiB上限の保持も含む。

## VM統合と37ケース

同じCテストを-DTRANSFER_VM_TESTでビルドすると、部品16＋88に加えVM経由37ケースを検査する。
launch_argument_editorは名前検証→子確保→初期化→ロード成功→引数配置→実行→解放の順に処理する。
子のメモリ0xB00〜0xB1Fが起動名、R0=0xB00、他レジスタ0、SP=0x100000、zero flag=falseで始まる。
HALTだけが成功0で、他の停止・ロード・確保失敗は1。親はR0以外を保持し、fetch後のPCへ戻る。
子からの6/8/11はopen・確保より前に拒否する。

テストはfopen/read/closeとmalloc/freeを置換して故障と資源解放を検査する。
親の全メモリ・全レジスタ・PC/SP・フラグ・running/is_childを比較し、
最初の命令がHALTの子では解放直前の全状態から初期レジスタと引数領域以外のメモリ保持を照合する。
正常・空名・31 byte名・メモリ両端・最大イメージ・不正引数・子の要求・確保/各I/O故障・
短すぎる/大きすぎるファイル・不正命令・RET・子の状態変更・再初期化・欠落・EOFを含む。

## shellとeditorの操作

新argument-shellのread_lineはLFまで入力を消費し、63 byte超過とNULを記録する。
保存済みバッファから切り詰めたeditを推測せず、入力中の完全な先頭トークンを追跡する。
60空白＋edit aや63 byteを超える末尾空白でもEditor failed.とし、子を起動しない。
CRは無視し、edit以外のecho等の既存入力規約を引き継ぐ。
prepare_nameが半角空白を正規化し、長さと内部空白を検査する。文法はhostでも再検査する。

新argument-editorは最初のsyscallより前に起動名を0xB20へコピーし、空名/直接起動ならline.txtを設定する。
起動時は空の本文で、自動loadはしない。名前なしsave/loadは既定名、明示名はその操作だけに使う。
両操作は9/10を使い、旧4/5は変更しない。失敗時に本文・既定名を保持し、quit/EOFで自動保存しない。
R0=0での直接起動と、R0=0xB00でhost検証済みの起動名を受ける入口だけがABIの対象である。

## 入出力445ケースと配置

tools/test-editor-name-transfer.pyは固定のstdout全文・空stderr・終了コードとファイルbyteを照合する。
046から引き継いだベクトルを新editorの直接157・shell経由156ケースで確認する。
1件の差はmonitorからeditorを再起動するベクトルを直接群でだけ実行するためである。
起動名52・shell52・起動/復帰28を加えて445。各群内のケース名の重複も検査する。

起動名による保存/復元、明示別名後の既定名、欠落・不正本文・ディレクトリ失敗、
長さ31/32、行全体63/64、NUL・長い先頭空白、共有入力・EOF、多重起動拒否を含む。
1000回の子初期化と1000回のeditor起動、monitor復帰も確認する。
各ケースのファイルは一時ディレクトリ内に作り、作業ディレクトリの既存ファイルを上書きしない。

| 生成物 | 命令 | 命令byte | 文字列 | 文字列byte | 合計byte | 末尾の次 |
|---|---:|---:|---:|---:|---:|---|
| argument-shell.bin | 254 | 1016 | 14 | 287 | 1303 | 0x517<=0x800 |
| argument-editor.bin | 310 | 1240 | 18 | 408 | 1648 | 0x670<=0x800 |

入力0x800〜0x83F、名前作業0x840〜0x85F、本文0x900〜0x93F、入力状態0xA00/0xA01。
子の起動名0xB00〜0xB1F、既定名0xB20〜0xB3F。スタックは各VMの0x100000から下向き。
文字列全byte、必要syscallの個数と責務外syscallの不在、両binとrun-childの再アセンブル全byte一致を確認する。

## 実行と証拠

```sh
make test-editor-name-transfer-parts test-editor-name-transfer
make run-argument-shell
make run-argument-editor
```

開始基準はwp/codex-047-start.json。コマンド・終了コード・時刻はwp/codex-047-evidence.json、
生ログはwp/codex-047-log-01.txt以降、完了報告はwp/codex-completion-report.md。
部品の先行通過は02、VM統合後は03、最終対象テストは09、実装後の既存回帰は10、自己テスト12、既存cmp13。
別ビルドVMとMakefile通常入口の確認は15以降を参照する。

失敗も保存した。04/05のbuildは新asmでassembler未対応のADD/MOVを使用したためで、既存構文だけで修正して06で生成した。
07は新テストの長さ65/4096で表示名が重複したため、名前に長さを付加した。
08はfetch失敗を意図したテストがjump先検査で止まったため、子が末尾へ命令を書いてから分岐して次fetchを失敗させる入力へ修正した。
診断期待値を実際のfetch先0x100000へ訂正し、異常停止・親復帰の検査を維持した。ケース追加・削除はない。
11/14の別ビルド確認は一時ディレクトリにMakefileの依存ソースが足りず失敗し、依存を揃えて15で通過した。
旧テストの緩和・skip・期待値変更は行っていない。
