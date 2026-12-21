# Handmade VM Roadmap

最終整理: 2026-12-18。実装の現在地と次の候補は[現在地と今後の進行方針](#current-status)にまとめる。この技術ロードマップでは、記事番号と実装段階を区別し、実装済みの機能と今後の設計候補を分けて記録する。

## Goal

自作CPUの上に自作OSを載せ、その上で自作シェルを動かし、最後に自作エディターを開ける仮想マシンを完成させる。

手書きで学習しながら進める具体的な作業方法は `HANDWRITING_GUIDE.md` にまとめる。

最終的な構成は次の形を目指す。

```text
host macOS（Linux対応は保留、2026-12-10時点）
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

## 現在地と今後の進行方針（2026-12-21更新）

2026-12-12、L4第10回の生成物・回帰・最終確認をmacOSの範囲で実施した。D7と第9回の通常/独立364ケース・回帰8コマンド・再起動/保持の証拠を項目別に照合し、正本8ファイルと依存ソースの版・SHA256、全4,146命令の位置と種別、742ラベル、領域の非重複、CALLIの静的14,530状態を再確認した。別出力への再生成binは19,181 byteで既存binと全byte一致した。不足していた復旧失敗時のRELEASE呼出しを全体入口から1論理ケース（通常OS境界の計測版と製品VM）で追加検証し、RET/SP・本文/媒体/記録保持を確認した。動的通過CALLIは第9回との和集合で152/159地点、残る7地点はmainの振分け上到達しない経路であり、全分岐の動的網羅とはしない。全体364ケースは第9回の実績、追加1ケースは第10回の実績として分ける。旧サンプルと既存データは保持した。記録先は[HANDOFF](manual/HANDOFF.md)、操作・検証入口は[programs/README](programs/README.md#disk-multiline-editor)を参照。Linux対応・実I/O確認は保留する。2026-12-12、記録修正の再監査は合格・指摘無しを受領した。その後、recover-disk確認時のOPEN_BEFORE・FS検査・INSPECT失敗時の表示を現行実装に合わせてD4-Bの規約とし、表示の未決を解消した。実行した追加確認はFS検査失敗の1ケースだけで、他2つの失敗は実装読解による確認である。2026-12-12、この表示仕様改訂分も監査合格・指摘無しを受領した。ユーザー依頼「ではコミットして終了してください。」により、第10回の監査済み成果と終了記録をこのローカルコミットに記録して終了する。2026-12-12、Day 53の記事配分を第33〜37回の5回・各約15,000字に定めた。配分と担当境界はarticles/ROADMAP.mdの段階L配分を参照する。2026-12-15に第33回の構成案と本文を作成した。2026-12-16に第33回の公開済みをユーザー申告で確認した。同日に[第34回の構成案](articles/2026-12-16-vm-disk-multiline-editor-053-outline.md)を作成した。同日に[第34回のWordPress用本文](articles/unix-cafe-handmade-vm-34.txt)を作成した。同日に第34回を初読者向けに改稿した。改稿版の指摘3点の修正を確認し、技術レビューを完了した。第34回のWordPress実画面の確認と公開はユーザーが担当する。2026-12-18に[第35回の構成案](articles/2026-12-18-vm-disk-save-recovery-053-outline.md)を作成した。同日に[第35回のWordPress用本文](articles/unix-cafe-handmade-vm-35.txt)を作成し、正常保存と媒体欠落の実演および復旧記録の照合を行った。同日に第35回を初読者向けに改稿し（可視29,855字・h2見出し9件・205ブロック、字数はユーザー了承済み）、改稿版の技術レビューの指摘7点を修正した。再レビューで合格・指摘無しとなり、技術レビューを完了した。同日に第35回のブログ公開済みをユーザー申告で確認した。2026-12-19に[第36回の構成案](articles/2026-12-19-vm-disk-text-recovery-053-outline.md)を作成。同日に構成案の監査指摘2件を修正し、再監査で合格・指摘無しを確認した。同日に[第36回のWordPress用本文](articles/unix-cafe-handmade-vm-36.txt)を作成（可視30,083字・h2見出し8件・226ブロック）。媒体欠落時の復元・本文退避・確認解除と再確認・復元成功、記録と媒体の保持を実演で確認した。同日の本文監査指摘4件を修正した。同日の本文再レビューで合格・指摘無しとなった。第36回のWordPress実画面確認と公開は未実施。2026-12-21に[第37回の構成案](articles/2026-12-21-vm-disk-restore-cleanup-053-outline.md)を作成し、監査指摘の呼出し順・拒否条件・作成手順・進行記録を修正した。同日の構成案再監査で合格・指摘無しとなった。同日に[第37回のWordPress用本文](articles/unix-cafe-handmade-vm-37.txt)を作成（改稿前可視36,783字・h2見出し8件・271ブロック）。正常媒体・欠落媒体の復元、満杯時の拒否、forgetと空き枠再利用を実演し、媒体・既存記録を照合した。同日の本文監査は条件付き合格。loadの退避対応と実演のシェル手順の説明を修正した。同日の本文再監査で合格・指摘無しとなった。同日に初読者向けに改稿し（可視45,362字・h2見出し8件・324ブロック、タイトル除き45,312字）、技術レビューで指摘した9点を修正した。改稿版の技術再確認は合格・指摘無し。字数の扱いはユーザー判断待ち。WordPress実画面確認・公開は未実施。記事の進行と担当範囲は[記事ROADMAP](articles/ROADMAP.md#l-article-plan)を参照する。

2026-12-11、[収容方式の比較と改訂内容](manual/specs/053-editor-capacity-proposal.md)に基づき、Git管理asmを正本、D先行・B/C非必須、新editor専用FS作業域だけを+0x2000（0x6000〜0x67FF）へ移動・editor作業域据置・コード末尾の次<=0x5000とする規約へ改訂した。D2/D5/D6/D7、L共通配置、include/復旧仕様へ反映済み。本文保護比較のGET_BODY転送/比較先も0x6400とし、D4-Bの表示全文を維持する。番地移動・新配置の部品/1操作接続を実装・検証した。共有FS5,445・基本1,431・保存169・復旧248を通常/独立ビルドで確認し、両接続入りprobeでも保存169＋復旧248が通過した。両接続入りprobeは18,481 byte、末尾の次0x4831、最小SP=0xFFFF4で、新上限以内。同日、[対話用mainと全体検証](manual/specs/053-disk-multiline-editor.md#editor-interactive-stage9)を実施した。通常/独立ビルドで364ケース（旧編集280＋全体84）、全体bin19,181 byte、742ラベル、最大CALLI3段・最小SP=0xFFFF4を確認した。直接/monitor再起動で明示load、故障後の新VMで明示本文/媒体復元を確認した。全体実装の条件付き合格後、コメント/記録の指摘修正も再監査で合格した。監査側のテスト未再実行と未確認事項はHANDOFFの受領記録に保持する。監査済みの第9回成果はd23ee1aへローカルコミット済み。第33回の構成案は、第10回の監査・コミットの後に記事進行に従って扱う。以下の旧配置・部分probeの実績とは区別する。

I〜Nの進行順は2026-11-24に定めた。この節は2026-12-15時点の到達点に合わせて更新し、実装・検証済みのI・J・K1・K2と、L4の全体実装・検証まで進めたLと、これから設計するM・Nを区別する。上のアンカーは旧見出しへの内部リンクを保つために残す。

2026-12-11現在、段階Lは050→051→052→053の順に進め、L1のブロック入出力、L2の媒体形式・初期化・一覧、L3の名前付きファイル操作まで実装・検証済み。L4のeditor接続はsave・backup・loadと復旧・記録管理の1操作接続を実装・検証し、[editor仕様](manual/specs/053-disk-multiline-editor.md)の配置・入力/通知・復旧経路は規約、D6/D7の部分実績は以下に分け、新editor全体は同日の[全体実績](manual/specs/053-disk-multiline-editor.md#editor-interactive-stage9)で検証・測定した。[復旧仕様](manual/specs/053-disk-editor-recovery.md)と[復旧hostサービス](manual/specs/053-recovery-host-services.md)も規約・確認計画まで確定している。include機能と小さい学習例は2026-12-05に実装・検証した（機能93ケース、学習例14ケース、各6命令・34 byteの分割前後bin一致）。新editor専用の共有FS断片を作成し、案Aの省コード化まで実装・検証した（5,421入力から5,445公開操作ケース、共有部品1,322命令・5,417 byte）。host記録基本部品も実装・部品検証した（管理1/2/3/4/5/8/15、396プロセスケース・458 driver呼出し、通常OS境界2ケース）。2026-12-06にhost媒体部品と公開dispatchを[媒体処理の改訂規約](manual/specs/053-recovery-host-services.md#media-open-questions)へ合わせて修正・部品検証した（516ケース・1,250呼出し、通常OS境界30ケース・45呼出しと実乱数による保存/復元2ケース）。ID別生一時媒体の後始末・照会/削除、DELETE_CHECK 104=0、COMMIT公開前後の失敗状態を確認した。2026-12-06、第4回の実装・仕様改訂・修正は厳格監査で合格（指摘無し）。2026-12-10、ブロック入口とVMの16/14/15接続・終了/親子経路を実装し、macOSの通常/独立ビルドで検証した（[範囲](manual/specs/053-recovery-host-services.md#vm-stage5)）。記録VM396・媒体VM516、追加ブロック部品98・VM188・通常OS境界188・直接/monitor9ケースが通過し、独立再生成の既存33 binが開始時のサイズ/SHA256と一致した。2026-12-10、Linux対応・独立ビルド・実I/O検証を保留とし、当面はmacOSを対象とする。第5回はmacOS範囲の実装・検証済みとして扱い、Linux検証を次工程の開始条件にはしない。2026-12-10、第6回のeditor基本部品を実装・検証した（[範囲](manual/specs/053-disk-multiline-editor.md#editor-parts-stage6)）。編集226・変換/名前569・追加636ケースが通常/独立ビルドで通過した。基本部品のprobeは10,113 byteで、新editor全体の生成物ではない。2026-12-11、第7回のsave・backup・load接続を実装・検証した（[範囲](manual/specs/053-disk-multiline-editor.md#editor-storage-stage7)）。通常/独立ビルドで各169ケース（試験境界160・通常OS境界9）が通過し、接続probeは12,229 byte、最小SP=0xFFFF4。同日、第8回の[復旧・記録管理の接続](manual/specs/053-disk-multiline-editor.md#editor-recovery-stage8)を実装・検証した。通常/独立ソースビルドで各248ケース（試験境界239、通常OS境界9）が通過した。接続probeは16,305 byte、3,509命令、107文字列2,264 byte、整列5 byte、649ラベル、末尾の次0x3fb1、最小SP=0xFFFF4。対話型editor全体の統合・再起動検証は同日の全体実績を参照。同日、[両接続断片の収容測定](manual/specs/053-disk-multiline-editor.md#d2-combined-capacity-2026-12-11)では対話用mainなしで18,417 byteとなり、上限16,384 byteを2,033 byte超えた。旧配置では収容未達。2026-12-11にD先行・新上限20,480 byteへ規約を改訂したが、配置移動後の1操作probeは18,481 byteで新上限以内と実測した。対話用main込みは19,181 byteで、全体検証は同日の全体実績を参照。

2026-12-05、[同一行ラベル](manual/specs/053-small-asm-include.md#include-label-rule)はincludeと同じ行に書かず、前の単独ラベルで位置を示す規約とした。同日、[最上位入力の相対パス](manual/specs/053-small-asm-include.md#top-level-input-path)はコマンド実行時の作業ディレクトリから解決する規約とした。同日、[入力読込み/展開資源の失敗](manual/specs/053-small-asm-include.md#include-resource-failure)は組立て失敗として指定出力を保護し、資源を解放する規約とした。同日、[include仕様カード](manual/specs/053-small-asm-include.md)をDay 53の補助カード（053-small-asm-include.md）とした。同日、[editor収容の再試算](manual/specs/053-disk-multiline-editor.md#d2-capacity-2026-12-05)で、現行の配置・上限のままでは収まらない見込みとなり、D2の収容を未決とした。同日、[include仕様I8](manual/specs/053-small-asm-include.md#fs-split-layout)を改訂し、共有FS断片は新editor専用とし、Day 52のfs-consoleは変更しない方式とした。同日、D2の収容は新editor専用の共有FSを省コード化する案Aを規約とし、その時点では段階Lの仕様カードに未決の項目は無いとしていたが、2026-12-06に生一時媒体の運用、DELETE_CHECKの104、after公開後COMMIT失敗時の状態を未決事項へ戻した。共有FS部品までの実装・検証を終え、host媒体保存・復旧処理（第4回）は2026-12-06に実装・部品検証した。2026-12-06にこの3群の規約を改訂した。2026-12-06にこの3群へ実装/テストを適合させ、部品検証を完了した。2026-12-06、第4回の実装・仕様改訂・修正の監査は合格（指摘無し）。2026-12-10、VM入口への統合（第5回）を実装・macOS検証した。Linuxでの独立ビルド・実I/O確認は未実施のまま保留とする。第5回のmacOS範囲の実装・検証と、保留したLinux対応を区別する。2026-12-10、editor基本部品（第6回）を実装・検証した。2026-12-11、save・backup・loadの接続（第7回）を実装・経路検証した。2026-12-11、復旧・記録管理の接続（第8回）を実装・検証した。旧配置での両断片測定は18,417 byteで旧上限に収容未達だった。2026-12-11の規約改訂に沿ってD2のDを先行し、B/Cを必須工程とせずFS作業域を移動・検証した。第6〜8回でも容量を測る方針に従い、本体実装時まで持ち越さない。対話用mainを含む最終収容・全体検証は同日の全体実績を参照。host部品の実装・検証の前提は次段落を参照する。

host別API/SDKとの照合とclose(EINTR)後の資源解放の根拠は、2026-12-05に[復旧hostサービスC5](manual/specs/053-recovery-host-services.md#c5-evidence-2026-12-05)で照合した（macOSは資料と動作、Linuxは資料のみ）。2026-12-10にmacOSでhost/VM入口を独立ビルド・実I/O確認した。Linuxでのビルド・実I/Oは未実施で、2026-12-10時点では対応とともに保留とする。D6段階2以降はmacOSを対象に進める。host別の独立ビルド・実I/O確認は対応を宣言するための未実行条件であり、規約の確定と区別する。実装・仕様確定の経緯と過去の測定記録は[WORKLOG](manual/WORKLOG.md)を参照する。

### 第27回までの到達点と、次に検討すること

段階Iの名前付き保存・読み込みと、段階Jのshellから子editorへの名前転送は、実装・検証・監査まで完了した。Jの実装は818202fへコミットしGitHubへpush済み。第26回はI、第27回はJを主題として、構成案と本文を作成済み。記事の公開状況はこの文書では確認していない。

Day 47のサンプルはprograms/argument-shell.asmとprograms/argument-editor.asmで、edit [name]から独立した子VMを起動し、名前をsave/loadの既定名として使う。本文は空から始まり、復元は明示load。旧programs/shell.asm・editor.asmと、直接起動するnamed-editorも比較用に保持している。

2026-12-02、K1の[Day 48](manual/specs/048-multiline-editor.md)の仕様に沿って、部品・新サンプル・生成物・回帰の確認まで完了した。新programs/multiline-editor.asm/.binは直接またはmonitorから起動し、メモリ上の最大8行・各63 byteを行番号で表示・挿入・置換・削除する。部品226・入出力282ケース通過、binは463命令・2175 byte。既存shell/editor・syscallは保持し、新サンプルは保存やshell接続を持たない。2026-12-02、K2の[Day 49](manual/specs/049-multiline-storage.md)の仕様に沿って実装・検証を完了した。新stored-multiline-editorは直接/monitor起動で、8行×各63 byteをLF形式で名前付き保存・明示復元する。既定はlines.txt、明示別名は操作ごと。新12/13は最大512 byteの転送だけを行い、VM上で行列を変換する。host部品136・VM136・変換569・I/O377件通過、binは711命令・3323 byte。Kの保存後の同じ行列復元まで到達した。shell接続・起動名転送・自動load/saveは追加していない。Lは[Day 50の仕様](manual/specs/050-block-storage.md)に沿ってブロック転送まで実装・検証した。2026-12-03、媒体形式・初期化・一覧（051）も実装・検証した。2026-12-03、名前付きファイル操作（052）も実装・検証した。editor接続（053）は保存・復旧・記録管理に続き、対話型mainと全体/再起動検証まで実施した。

| 段階・状態 | 中心となる変化 | 到達点・成功条件 | 確定した要点／これから決めること |
|---|---|---|---|
| I・Day 46実装／第26回本文作成済み | editor内で保存先・読み込み元の名前を選ぶ | save memo.txt / load memo.txtで保存・復元。部品152・VM152・I/O157件通過 | named-editorを直接起動。名前は1〜31 byte、本文は0〜63 byte。名前なしはline.txtで、指定名を操作間で記憶しない |
| J・Day 47実装／第27回本文作成済み | shellからeditorへファイル名を渡す | edit memo.txtで子が名前を受け取り、保存・読み込みに使う。ロード16・名前88・VM37・I/O445件通過 | SYSCALL 11で子0xB00へ名前をコピーし、子R0で示す。起動名を既定名として保持。自動loadせず、欠落時は明示loadが失敗して続行 |
| K・Day 48/49実装・検証済み | 行単位の複数行編集と保存・復元 | K1部品226/I/O282、K2部品136/VM136/変換569/I/O377件通過。保存後に同じ行列を復元できる | 8行×各63 byte。新12/13で最大512 byte転送、LF形式・既定lines.txt・load全体検証後反映。shell接続/raw mode/画面制御は含めない |
| L・L1〜L4実装・検証済み（L4の監査・指摘修正再監査は合格、Linux対応・検証は保留） | 仮想ディスクから自作ファイルシステムへ | 固定サイズのブロックを読み書きし、VM側で名前とデータを管理する | L1〜L4：512 byte×16 block。L1はhost102/VM100/作成部品6/guest38/I/O73、L2はVM部品2,223/I/O77、L3は新部品3,780/複製部品2,223/I/O128通過。8ファイル×512 byteの固定配置。VM側で名前を管理し、最後に新editorへ接続。詳細はL仕様を参照 |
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
