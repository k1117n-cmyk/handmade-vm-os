# Handmade VM Roadmap

最終整理: 2026-12-03。実装の現在地と次の候補は[現在地と今後の進行方針](#current-status)にまとめる。この技術ロードマップでは、記事番号と実装段階を区別し、実装済みの機能と今後の設計候補を分けて記録する。

## Goal

自作CPUの上に自作OSを載せ、その上で自作シェルを動かし、最後に自作エディターを開ける仮想マシンを完成させる。

手書きで学習しながら進める具体的な作業方法は `HANDWRITING_GUIDE.md` にまとめる。

最終的な構成は次の形を目指す。

```text
host macOS/Linux
  -> 自作VM本体 C
  -> 自作CPU ISA
  -> 自作OS
  -> 自作shell
  -> 自作editor
```

参考にする既存教材とコード:

- CPU/VM: `../LC-3VM/lc3.c`
- OS: `../os_dev/os_book_code/*/os.asm`
- Shell: `Tutorial - Write a Shell in C`
- Editor: `kilo`

これらは、今回の企画で組み合わせて使う部品ではない。

今回の企画では、自作CPU、自作VM、自作OS、自作シェル、自作エディターを、学習しながら一から手書きで組み上げる。既存教材は、仕様や実装で迷ったときに後から照合するための参考資料として扱う。

つまり、最初から `lc3.c` や `emu.py` を土台にして移植するのではなく、現在の `handmade-vm-roadmap` の中で、1命令、1syscall、1機能ずつ小さく設計して実装する。

## Direction

この企画の中心は、既存コードの移植ではなく、手書きで理解できるVMを育てること。

学習用VMの現在仕様は `manual/specs/000-machine-state.md` を基準にする。

- 1MB memory
- 32bit instruction
- アドレス値・PC・SPは32bit。使用できるメモリ範囲は `0x00000..0xFFFFF`、命令の即値フィールドは20bit
- `R0`-`R7`, `SP`, `PC`
- `SYSCALL 0`: 1文字と改行を表示
- `SYSCALL 1`: 0終端文字列を表示
- `SYSCALL 2`: host標準入力から1 byteを読む
- `SYSCALL 3`: 1文字を改行なしで表示
- `SYSCALL 4` / `5`: 固定名line.txtへ1行を保存・読み込み
- `SYSCALL 6`: 固定のrun-child.binを独立した子VMで同期実行
- `SYSCALL 8`: 固定のeditor.binを独立した子VMで同期実行（7は未実装）
- `SYSCALL 9` / `10`: 名前を指定して1行を保存・読み込み（R0=本文、R1=名前）
- `SYSCALL 11`: R0が指す起動名を独立した子のargument-editor.binへ渡して同期実行（結果0/1をR0へ返す）
- `SYSCALL 12` / `13`: 名前付きファイルへ最大512 byteを保存・読み込み（R0=転送領域、R1=名前、R2=長さ/容量）
- `SYSCALL 14` / `15`: disk.imgの指定blockを512 byte読み込み・書き込み（R0=転送領域、R1=番号0〜15）

未実装の長期候補は[Implementation Notesの一覧](#未実装の長期候補)を参照する。

既存の `os.asm` と `os.bin` は、すぐに動かす対象ではなく、将来の到達例として参照する。必要な概念は現在仕様に合わせて小さく作り直す。

基本命令を追加した順序と今後の判断方針は、ブログ記事とのつながりを含めて [manual/NEXT_INSTRUCTION_GUIDELINES.md](manual/NEXT_INSTRUCTION_GUIDELINES.md) にまとめる。

外部バイナリの読み込みと入出力に加え、Day 43で固定名line.txtへの保存・読み込み、Day 44で別プログラムの同期起動と復帰を実装した。Day 45では `programs/shell.bin` と `programs/editor.bin` を分け、shellのeditからeditorを起動して、終了後にshellへ戻るところまで進んでいる。

editorはset / show / save / loadを持ち、本文は最大63 byte。毎回空で起動し、復元には明示loadを使う。quitとEOFでは自動保存・確認質問を行わない。保存はline.txtへ直接上書きし、保存途中の失敗では旧ファイル保持を保証しない。load失敗時は編集内容を保持する。

2026-11-24、I〜Nの進行方針と[Day 46の仕様](manual/specs/046-named-line-storage.md)を定めた。段階Iは部品確認・VM統合・named-editorの入出力検証まで完了。既存shellのeditは従来のeditorを起動し、新named-editorは直接起動する。最終監査は合格。実装を0a29aa8へコミットし、第26回の構成案と本文を作成した（未公開下書き）。2026-12-01、段階Jの[Day 47](manual/specs/047-editor-name-transfer.md)に沿って、新argument-shell/editorでの名前転送・保存/読み込み・親復帰の実装と検証を完了した。ブログの説明順は `articles/ROADMAP.md`、再開点は[HANDOFF](manual/HANDOFF.md)を参照する。

<a id="第25回から先の進行方針2026-11-24承認"></a>

<a id="current-status"></a>

## 現在地と今後の進行方針（2026-12-03更新）

I〜Nの進行順は2026-11-24に定めた。この節は2026-12-03時点の到達点に合わせて更新し、実装・検証済みのI・J・K1・K2と、L3まで実装・検証したLと、これから設計するM・Nを区別する。上のアンカーは旧見出しへの内部リンクを保つために残す。

2026-12-03、Lは050→051→052→053の順で段階ごとに実装・検証を進めている。050はブロック入出力、051は媒体形式・初期化・一覧まで実装・検証した。050のhost102/VM100/作成部品6/guest38/I/O73件を保持。051の[詳細規約](manual/specs/051-disk-directory.md#l2詳細規約2026-12-02)に沿うfs-inspectは、VM部品2,223・統合I/O77ケース通過、1,667命令・17文字列・7,069 byte。header→directoryの全検査後に一覧を出し、mkfs YESだけが17回の明示初期化を行う。最大CALLI3段・12 byte、最小SP=0xFFFF4。既存回帰・自己テスト・再アセンブル一致・独立ビルドを確認した。2026-12-03、[052の詳細規約](manual/specs/052-fixed-slot-filesystem.md#l3-detail-proposal)に沿うfs-consoleとVM側put/get/removeを実装・検証した。新規・上書き・取得・削除・最小空き再利用、別VM再起動での復元を確認。新部品3,780ケース、複製した051部品2,223ケース、console統合128ケース通過。binは3,054命令・25文字列・12,803 byte、末尾の次0x3203<=0x4000。最大CALLI3段・12 byte、最小SP=0xFFFF4。R2はput/getでは限定範囲を退避し、検索はR0に一致項目・R3に最小空きを返し、removeでは検索を含む全経路でR2を保持する。既存回帰・自己テスト・独立ビルド・再アセンブル一致も確認した。asmは名前付き分岐を使う編集用の正本であり、assemblerのラベル定義数上限は1,024。053のeditor接続は未実装で、次の候補はその詳細仕様の検討。読者の確認はローカル作業ディレクトリの媒体と画面通知で完結させる。

### 第27回までの到達点と、次に検討すること

段階Iの名前付き保存・読み込みと、段階Jのshellから子editorへの名前転送は、実装・検証・監査まで完了した。Jの実装は818202fへコミットしGitHubへpush済み。第26回はI、第27回はJを主題として、構成案と本文を作成済み。記事の公開状況はこの文書では確認していない。

Day 47のサンプルはprograms/argument-shell.asmとprograms/argument-editor.asmで、edit [name]から独立した子VMを起動し、名前をsave/loadの既定名として使う。本文は空から始まり、復元は明示load。旧programs/shell.asm・editor.asmと、直接起動するnamed-editorも比較用に保持している。

2026-12-02、K1の[Day 48](manual/specs/048-multiline-editor.md)の仕様に沿って、部品・新サンプル・生成物・回帰の確認まで完了した。新programs/multiline-editor.asm/.binは直接またはmonitorから起動し、メモリ上の最大8行・各63 byteを行番号で表示・挿入・置換・削除する。部品226・入出力282ケース通過、binは463命令・2175 byte。既存shell/editor・syscallは保持し、新サンプルは保存やshell接続を持たない。2026-12-02、K2の[Day 49](manual/specs/049-multiline-storage.md)の仕様に沿って実装・検証を完了した。新stored-multiline-editorは直接/monitor起動で、8行×各63 byteをLF形式で名前付き保存・明示復元する。既定はlines.txt、明示別名は操作ごと。新12/13は最大512 byteの転送だけを行い、VM上で行列を変換する。host部品136・VM136・変換569・I/O377件通過、binは711命令・3323 byte。Kの保存後の同じ行列復元まで到達した。shell接続・起動名転送・自動load/saveは追加していない。Lは[Day 50の仕様](manual/specs/050-block-storage.md)に沿ってブロック転送まで実装・検証した。2026-12-03、媒体形式・初期化・一覧（051）も実装・検証した。2026-12-03、名前付きファイル操作（052）も実装・検証した。editor接続（053）は未実装。

| 段階・状態 | 中心となる変化 | 到達点・成功条件 | 確定した要点／これから決めること |
|---|---|---|---|
| I・Day 46実装／第26回本文作成済み | editor内で保存先・読み込み元の名前を選ぶ | save memo.txt / load memo.txtで保存・復元。部品152・VM152・I/O157件通過 | named-editorを直接起動。名前は1〜31 byte、本文は0〜63 byte。名前なしはline.txtで、指定名を操作間で記憶しない |
| J・Day 47実装／第27回本文作成済み | shellからeditorへファイル名を渡す | edit memo.txtで子が名前を受け取り、保存・読み込みに使う。ロード16・名前88・VM37・I/O445件通過 | SYSCALL 11で子0xB00へ名前をコピーし、子R0で示す。起動名を既定名として保持。自動loadせず、欠落時は明示loadが失敗して続行 |
| K・Day 48/49実装・検証済み | 行単位の複数行編集と保存・復元 | K1部品226/I/O282、K2部品136/VM136/変換569/I/O377件通過。保存後に同じ行列を復元できる | 8行×各63 byte。新12/13で最大512 byte転送、LF形式・既定lines.txt・load全体検証後反映。shell接続/raw mode/画面制御は含めない |
| L・L1/L2/L3実装・検証済み、L4未実装 | 仮想ディスクから自作ファイルシステムへ | 固定サイズのブロックを読み書きし、VM側で名前とデータを管理する | L1〜L4：512 byte×16 block。L1はhost102/VM100/作成部品6/guest38/I/O73、L2はVM部品2,223/I/O77、L3は新部品3,780/複製部品2,223/I/O128通過。8ファイル×512 byteの固定配置。VM側で名前を管理し、最後に新editorへ接続。詳細はL仕様を参照 |
| M・未着手 | VM上のOSサービスと起動・復帰 | 常駐コードがサービスを提供し、shellやアプリの終了後に制御を取り戻す | サービス入口、OS/shell/アプリの配置、ロード先、PC/SP・レジスタの保存と終了規約。現在の独立子VMとの違いを設計する |
| N・未着手 | キー入力と画面編集 | キー操作でカーソルと本文を更新し、保存してshellへ戻る | raw mode、キー列、端末復旧、画面状態と再描画を分ける。OS・保存規約が動くところまで進んでから取り組む |

I・Jの名前指定・親子転送に続き、K1でメモリ上の行のデータ構造を実装した。K2で保存・復元まで実装した。Lの保存基盤は2026-12-03にL3の名前付き保存・取得・削除まで実装・検証した。MのOSサービス、Nの画面編集は引き続き未設計である。1つの記事に複数の新しい仕組みを詰め込まず、データ・機械の約束・操作結果を追える単位で区切る。

2026-11-24にはL・Mを先行させる別案も比較したが、現在の進行方針はK→L→M→Nである。LとMの詳細な順序は、hostとVMの責務、ブロックサービス、常駐コードの配置を設計する時点で見直す。割り込み・MMU・複数タスクを先に実装する前提にはしない。

2026-12-02、第28回はK1/Day 48のメモリ内複数行編集を主題として構成案とWordPress用本文を作成した。K2/Day 49の保存・復元は後続回へ分ける。2026-12-02、第29回はK2/Day 49の保存・復元を主題とする構成案とWordPress用本文を作成した。記事の進行と原稿の所在はarticles/ROADMAP.mdを参照する。

### 残る工程と記事数の概算（2026-12-01）

2026-12-01時点では段階J（Day 47）まで実装・検証済みで、第27回の本文まで作成済みだった。この到達点から、複数行編集・自作ファイルシステム・VM上のOSサービス・画面編集までを進める記事数は、残り8〜12回程度を目安とする。
これは2026-12-01時点の概算であり、確定した記事番号・Day番号・完了予定ではない。工程の詳細仕様と記事の区切りは、各段階の仕様確定・実装・検証の結果を見て決める。

| 段階 | 工程の分け方の目安 | 記事数の概算 | 到達点 |
|---|---|---:|---|
| K：複数行編集 | メモリ上の行の保持・表示・追加・置換・削除、その後に改行を含む保存・読み込み | 2回程度 | 複数行を編集し、保存後に同じ行列を復元できる |
| L：仮想ディスクと自作FS | ブロック入出力、ディスク内の配置、ディレクトリと名前、データの保存・復元を段階的に扱う | 2〜4回程度 | VM側で名前とデータの対応を管理し、仮想ディスクへ保存できる |
| M：VM上のOSサービス | 常駐コードの配置とサービス呼び出し、shellの起動・復帰、editorまでの接続 | 2〜3回程度 | OSのコードへ制御を戻しながらshellやeditorを利用できる |
| N：キー入力と画面編集 | raw modeとキー列の入力、画面の表示・再描画、カーソル操作と編集・保存・端末復旧 | 2〜3回程度 | キー操作で複数行を編集し、保存してshellへ戻れる |
| 合計 | K〜Nの4段階 | 8〜12回程度 | 現在のGoalにあるVM上のOS・shell・editorの最小構成 |

見積もりは、1つの変更をソース・メモリ・入出力から追える単位で記事を区切る前提である。L・MはhostとVMの責務や配置の設計によって分割が増減し、必要なら詳細な実装順も見直す。Nもキー入力と画面描画を一度に詰め込まない。
開発日数・監査回数・完了日は見積もっていない。各工程では仕様案→仕様確定→部品確認→VM統合→生成物・入出力検証→監査→記事作成の順を保つ。日程や記事数に合わせて検証を省略しない。

I〜Nは実装の段階名で、記事番号やDay番号ではない。第26回（I）と第27回（J）の本文は作成済みで、K1は第28回、K2は第29回に対応し、LはDay 50〜53に対応し、記事は第30〜33回への配分案とした（詳細はL共通仕様・各段階の仕様カードとarticles/ROADMAP.md）。M・Nの記事番号/Day番号は未割り当て。K1のDay 48とK2のDay 49は2026-12-02に実装・検証済みで、Lは2026-12-03にDay 52まで実装・検証済みで、Day 53は未実装。上の8〜12回は分割数の概算であり、具体的な回の内容は仕様・実装・検証後に決める。新機能は既存サンプルとSYSCALL 4/5/6/8/9/10/11/12/13/14/15の約束を保持した追加として設計し、新しい番号・レジスタ・配置・上限は仕様書で定義する。

### 段階I・Jの完了記録

Day 46では新named-editorを直接起動し、名前付きsave/loadを実装した。名前1〜31 byte、先頭ASCII英数字、以後英数字・`.`・`_`・`-`。名前なしはline.txtで、名前を記憶しない。本文は0〜63 byte、load失敗時保持、saveは直接上書き。SYSCALL 9/10、R0=本文/R1=名前を使用し、既存4/5/6/8を保持する。

新binは296命令1184 byte＋16文字列366 byte＝1550 byte、末尾の次0x60E<=0x800。入力0x800、名前0x840、編集0x900、状態0xA00/0xA01を使う。旧サンプル・旧テストは保持し、回帰セットと自己テスト、再アセンブル一致を確認した。

2026-12-01、段階JはDay 47の仕様に沿って実装・検証を完了した。新argument-shellのedit [name]はSYSCALL 11で固定argument-editor.binを起動し、親R0の名前を子0xB00へコピー、子R0=0xB00で開始する。新入口のロード上限は0xB00 byte。起動名を名前なしsave/loadの既定名にし、名前なしeditはline.txtを使う。本文は空で起動し、自動loadせず、欠落ファイルは明示loadで失敗通知を出して編集を続ける。旧サンプルと既存syscallの規約は保持する。引用符・複数引数・複数行・画面制御はJの対象外。

### 記事と実装がずれないための区切り

1. 各段階の仕様案で、記事で見せる操作、変更する機械の約束、対象外を決める。
2. 仕様確定後、部品確認→統合→生成物と入出力の確認を行う。途中の候補を実装済みと記録しない。
3. 記事作成は実装・検証後に行い、仕様カード・ソース・bin・生ログと照合する。
4. 記録を更新するときは、対象文書内の現在地・表・次の候補を照合し、実装済み・本文作成済み・公開済みを分ける。過去記事へ新しい実装を遡って混ぜない。

## Milestones

### 1. CPU / VMの基礎（実装済み）

現在の `notes/vm.c` を、学習用の統合VMとして育てる。

現在の機能:

- 1MB の byte-addressed memory
- 32bit big-endian instruction fetch
- `PC = 0x00000000`
- register file
- condition flagsは段階的に追加する。現在は `CMP` / `JZ` / `JNZ` 用の `zero_flag` のみ
- stack with `PUSH` / `POP`
- basic instruction dispatch

命令は、ブログ記事で説明しやすい順に1つずつ追加する。現在は、次の基本命令まで進んでいる。

- `MOVI`
- `MOV`
- `ADD`
- `SUB`
- `CMP`
- `LDB`
- `STB`
- `LDDI`
- `STDI`
- `INC`
- `DEC`
- `PUSH`
- `POP`
- `CALLI`
- `RET`
- `JUMP`
- `JZ`
- `JNZ`
- `SYSCALL`
- `HALT`

外部バイナリローダーは、C配列に命令を直接置く段階から、`./handmade-vm programs/hello.bin` で実行する段階へ進むための節目として追加した。

VM・host側ツール・VM上のサンプルで完了した節目:

```text
1. 外部バイナリローダー
2. 小さな hello.bin の作成方法
3. hello.bin 版の最小デモ
4. small assembler
5. 入力系 SYSCALL
6. プロンプト付き1文字echo
7. h / q / その他の1文字コマンド判定
8. q まで待ち続ける1文字コマンドループ
9. 起動メッセージとhelp表示
10. Enterまでの入力をVM内メモリへ保存する入力バッファ
11. 引数なし起動で外部バイナリを選べるhost側monitor mode
12. 入力バッファの help / quit 文字列比較
13. 入力バッファ処理の CALLI / RET サブルーチン化
14. 文字列比較の共通サブルーチン化
15. 複数文字コマンドループと、上限後・CRLFの残り入力の処理
16. echoコマンドと、small-asmの命令・ラベル・文字列対応、echoの.asm移行（Day 36〜40）
17. コマンド名と本文の分割（Day 41）
18. 入力とは別の編集バッファで1行を保持・置換・表示（Day 42）
19. 固定名line.txtへの明示保存・読み込み（Day 43）
20. 固定の子プログラムを独立したVM状態で同期起動し、親へ復帰（Day 44）
21. shell / editorの分離と、editによる起動・復帰（Day 45）
22. 新named-editorで名前付き1行保存・読み込み（Day 46）
23. 新argument-shell/editorで起動名を子へ転送し、既定名で明示保存・読み込み（段階J・Day 47）
24. メモリ上の複数行編集と、LF形式での名前付き保存・復元（段階K・Day 48〜49）
```

現在の hello 実行:

```text
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm programs/hello.bin
```

`programs/hello.bin` の中身:

```asm
MOVI R0, 65
SYSCALL 0
HALT
```

期待出力:

```text
A
CPU halted.
```

Day 37で `tools/small-asm.c` は既存7命令に `LDB`, `STB`, `INC`, `CALLI`, `RET` を加え、12命令に対応した。Day 36のechoなど、文字列と配置が必要なサンプルは専用writerで生成する。Day 38で固定長命令列のラベル解決（分岐・CALLI、前方参照、重複・未定義の検査）まで完了した。Day 39でASCIIの0終端文字列、.align 4、MOVIのラベル参照を追加し、最小表示例まで確認した。Day 40でechoの.asm移行を完了。70命令と8文字列を421 byteへ詰めて配置し、固定バッファ0x500との非重複と既存echoの54ケースを確認した。絶対配置指示の追加は不要だった。Day 41でコマンド名と本文の分割を追加し、分割14ケース・入出力74ケースを確認した。Day 42で入力0x500と編集0x600を分け、set / showによる保持・置換・表示を実装した。部品8ケース、入出力75ケースを確認。

Day 43では固定名line.txtへ本文0〜63 byteを保存・読み込みするSYSCALL 4/5を追加した。Day 44では固定のrun-child.binを独立した子VMで同期実行するSYSCALL 6を追加した。Day 45ではshell / editorを分け、SYSCALL 8でeditor.binを起動する。ロード14・VM経由20・入出力265ケースを確認済み。shellは827 byte、editorは965 byteで、ともに入力領域0x500より手前へ配置する。[保存の仕様](manual/specs/043-line-storage.md)、[起動の仕様](manual/specs/044-program-launch.md)、[分離の仕様](manual/specs/045-shell-editor.md)を参照する。

Day 35までで、入力・比較サブルーチンを使った複数文字コマンドループが完成した。保存上限は63 byteで、上限後もLFまで消費する。CRは無視し、CR単独では入力を確定しない。

命令名の `JPI` / `JPZI` / `JPNZI` は参考教材側の呼び名で、現在のJUMP / JZ / JNZに相当する。small-asmが扱う表記とは区別する。

今後必要になれば、比較フラグやビット操作などを追加する。参考教材の `SBT` / `SBTI` / `NOT` / `JPUI` / `JPNUI` をそのまま実装予定とはせず、現在のISAで必要な意味・命令形式を仕様カードで定義する。`underflow_flag` は命令ではなく条件フラグの候補として扱う。

### 2. VM上のコマンドループからOSのサービスへ

OS風の入口として、起動メッセージ、1文字入力、行入力、組み込みコマンドは実装済み。Day 35ではhelp / quitを使う行単位のループまで進んだ。

```text
host側monitor（実装済み）
  ファイル名を読み、hostファイルを開く
  新しいVMへ.binを読み込んで実行する

VM上のプログラム（実装済み）
  表示・入力・固定名ファイルの保存/読み込みsyscallを使う
  shellが組み込みコマンドを処理し、run/editで独立した子VMを同期起動する
  editorで1行を編集し、終了後にshellのコマンド入力へ戻る
```

Day 43〜45のサービスはhost側のsyscall実装が提供する。固定名line.txtの読み書きと、固定の2プログラムを独立した子VMで同期実行する機能は実装済み。親のメモリ・スタックを保持し、正常HALTならR0=0、起動失敗や異常停止ならR0=1で戻る。

VM上に常駐するOS、仮想ディスク・自作ファイルシステム、任意パスの起動、汎用的なプロセス管理は未実装。今後必要になった段階で、現在のhost側サービスとVM上のOSが受け持つ範囲を小さく設計する。

hostファイル用syscallを追加する段階と、VM上に自作ファイルシステムを作る段階は分ける。

### 3. Shell v1（組み込みコマンドから育てる）

Day 36のecho、Day 41の本文分割、Day 42〜43の行編集・保存を経て、Day 45で独立した `programs/shell.asm` / `.bin` を追加した。

| 実装済みコマンド | 動作 |
|---|---|
| help | shellが受け付けるコマンドを表示 |
| echo [text] | 同じ行の本文を表示。単独ならText>で次の1行を読む |
| run | 固定run-child.binをSYSCALL 6で同期実行 |
| edit | 固定editor.binをSYSCALL 8で同期実行し、終了後にCommand>へ戻る |
| quit | shellを終了。host側monitorから起動した場合はmonitorへ戻る |

set / show / save / loadはeditorの責務であり、shellでは受理しない。旧program-launcherは従来のコマンドを保った別サンプルとして残す。

今後の候補と前提:

| 候補 | 必要になるもの |
|---|---|
| hexdump | 最初はVM内メモリの範囲指定と16進表示。ファイルを対象にするなら読み込み機能の拡張 |
| cat | 表示対象の選択と、ファイル読み込み・失敗時の規約 |
| clear | 端末表示の制御方法と、そのVM側インターフェース |

shell.binはVM上の独立プログラムとして実装済み。将来の常駐OSからshellを起動する構成は未実装であり、次の汎用実行規約とは区別する。

### 4. Executable ABI（固定起動は実装済み・汎用ABIは設計候補）

Day 44〜45で固定の子を起動する最小規約を実装した。SYSCALL 6/8はhost側で独立した子VMを初期化し、memory[0]へ読み込んでPC=0、SP=0x100000、R0〜R7=0、zero flag=falseで同期実行する。子の正常HALTで親R0へ0、それ以外の停止やロード失敗で1を返し、親の他レジスタ・メモリ・スタック・フラグを保持してsyscallの次へ戻る。

標準入出力と作業ディレクトリは共有する。子からのSYSCALL 6/8は起動せず失敗1を返す。任意パス・引数・任意の終了値は渡せない。

VM上の常駐OSとユーザープログラムの汎用ABIは未確定。以下は同一VMへの配置や汎用的な呼び出しを設計する場合の候補であり、現在の固定起動に必要な未決事項ではない。

設計時に決める項目:

- ロード先と入口アドレス。OSやshellのメモリを上書きしない配置。
- PC・SP・レジスタを起動時にどう設定し、復帰時に何を戻すか。
- 引数、戻り値、エラーを渡す場所。
- 呼び出し側と呼び出される側のどちらが各レジスタを保存するか。
- プログラムの終了をRETにするか、専用の終了syscallにするか。

現在の子VMは親とは別のメモリ配列を持つ。これはMMUによるアドレス空間の分離ではない。同一VMへロードする場合、入口を単純に0へ固定すると常駐するコードと衝突し得るため、別途配置や退避の設計が必要。

RETを終了方法にする場合は、呼び出し側が有効な戻り先をスタックへ積む必要がある。現在のHALTは実行中のVMを停止する命令であり、子VMの停止後にhost側の起動処理が親shellへ結果を返す。同一VM内のOSへ戻る終了syscallの番号や動作は未定。

read_lineやstring_equalのレジスタ利用は、現在のサンプル内の約束。すべてのプログラムに適用するABIとして確定したものではない。

### 5. Editor v1（段階的に追加）

既存エディターの設計を参考にしながら、1行の保持・置換から段階的に拡張する。現在は保存・読み込みとshellからの起動・復帰まで実装済み。

| 段階 | 状態 | 成功条件・必要なもの |
|---|---|---|
| メモリ上の1行編集 | Day 42で実装済み | 入力とは別のバッファで1行を保持・表示・置換 |
| 保存と読み込み | Day 43で実装済み | 固定line.txtへ本文0〜63 byteを明示save/load。失敗を通知 |
| shellから起動・復帰 | Day 45で実装済み | editで独立したeditorへ入り、quitでshellへ戻る |
| 名前付き1行保存 | Day 46で実装済み | 直接起動するnamed-editorでsave/load [name]。名前なしline.txt、本文0〜63 byte |
| 起動時の名前転送 | 段階J（Day 47）で実装済み | 新argument-shellのedit [name]で子へ起動名を渡し、明示save/loadの既定名として使う。自動loadは行わない |
| 複数行の編集 | 後に回す | 行のデータ構造、容量上限、行指定・追加・置換・削除の規約 |
| 画面全体を使う編集 | 後に回す | キー単位の入力、端末制御、カーソルと画面状態の管理 |

最初の行編集は現在のsyscallを使って始められる。raw mode、clear screen、move cursor、open / read / write / close、exitなどをすべて先に揃える必要はない。追加するインターフェースは各段階の仕様カードで決める。

段階Jで実装済みの操作（2026-12-01）:

```text
> edit memo.txt
```

2026-12-01、段階J（Day 47）でこの名前転送を実装・検証した。`make run-argument-shell`の`edit memo.txt`はargument-editorへ起動名を渡し、明示load/saveでその名前を使って、quitでshellへ戻る。本文は空で起動し、自動loadはしない。旧`programs/shell.bin`のeditは引数を受け付けず、旧editorの保存先はline.txtのまま保持する。直接起動するnamed-editorの操作ごとの名前指定も保持する。

### 6. C-like Application Layer

`Write a Shell in C` や `kilo` は、設計の考え方を学ぶために読む。

ただし、それらのCソースを今回のOSへそのまま移植することは当面の目標にしない。必要な処理だけを理解し、自作アセンブリまたは小さな専用言語で作り直す。

C ソースをそのまま自作CPUで動かすには、次が必要になる。

- 自作CPU向けコンパイラ、または既存コンパイラの backend
- assembler
- linker
- libc subset
- crt0
- syscall wrapper

これは後半の大きなテーマとして扱う。

当面は C の設計を読み、必要な処理を自作アセンブリまたは小さな専用言語で作る。

## Current Target

実装の現在地と次の候補は[現在地と今後の進行方針](#current-status)を参照する。
VMの起動・サンプルの操作・検証手順は[programs/README](programs/README.md)にまとめる。
作業再開時の確認は[HANDOFF](manual/HANDOFF.md)を参照する。

## Implementation Notes

既存教材から考え方を参考にしやすいもの:

- terminal raw mode
- Ctrl-C cleanup
- keyboard polling
- main execution loop structure
- optional trace output

実装済みで、今後も自作して拡張するもの:

- memory model
- register file
- instruction decoder
- syscall implementation
- binary loader

### 未実装の長期候補

次の機能は未実装で、現在のコマンドループを動かす前提にはしない。必要になった段階で設計する。

- 割り込み（interrupt model）
- MMU、ページング、ページフォールト、メモリ保護

## Recommended Repository Shape

```text
handmade-vm-roadmap/
  README.md
  ROADMAP.md
  manual/
    specs/
    test-code-explanations/
  notes/
    vm.c
    001-halt-test.c
    ...
  programs/
    hello.asm
    hello.bin
    later: os.bin
    later: pi.asm
    shell.asm
    shell.bin
    editor.asm
    editor.bin
  os/
    later: os.asm
  tools/
    write-hello-bin.c
    small-asm.c
```

既存教材ディレクトリを直接使うのではなく、このリポジトリの中で小さく設計し、実装し、確認する。
