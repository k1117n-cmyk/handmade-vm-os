# Worklog

このファイルは、過去に実際に行った作業を残すためのログです。

次回再開に必要な短い情報は [HANDOFF.md](HANDOFF.md) に置きます。

## 読者向け仕様への内部経緯の再混入を修正（2026-12-02）

ユーザーの指摘で、2026-12-01の743f9e3がDay 41〜47から承認経緯・作業指示を除いた整理だったことを確認した。
Day 48/49で再混入した同種の文言を仕様・解説・ROADMAPから除き、機能と技術上の規約を説明する形へ戻した。
manual/DOC_UPDATE_CHECKLIST.mdとwp/指示書/codex指示書.mdへ書き分けと保存後確認の恒常ルールを明記した。
内部の承認/監査/公開・コミット判断は本記録・WORKLOG・wpへ保持する。既存の作業履歴は変更していない。
開始基準wp/codex-reader-docs-start.json、差分wp/codex-reader-docs.diff、照合wp/codex-reader-docs-evidence.json、
生ログwp/codex-reader-docs-verification.log、報告wp/codex-completion-report.md。
文書のみでコードテスト・ビルド・bin再生成は行わない。コミット・pushは行っていない。

## Day 49・複数行の保存・復元K2を実装・検証（2026-12-02）

ユーザーが仕様案監査合格後に推奨12項目とDay 49を承認し、実装を指示した。
[仕様](specs/049-multiline-storage.md)を確定して部品→VM統合→変換部品→新サンプルの順に確認。
host136・VM136・変換569・I/O377件と既存回帰・自己テスト・cmp・047-smokeが通過。
別ビルドVM/assembler・通常入口・monitor復帰/再起動も確認した。
新binは711命令2844 byte＋20文字列479 byte＝3323 byte、末尾の次0xCFB<=0x2000。
再アセンブル全byte一致を確認。検証は[解説](test-code-explanations/049-multiline-storage.md)、
実行手順は[programs/README](../programs/README.md#day-49-複数行の保存と復元)を参照する。
開始基準wp/codex-049-start.json、承認仕様控えwp/codex-049-approved-spec-before-code.md、変換規約控えwp/codex-049-codec-spec-before-code.md、
コマンドwp/codex-049-evidence.json、生ログwp/codex-049-log-01.txt以降、報告wp/codex-completion-report.md。
部品03/VM04/変換06/生成07/新対象08/別ビルド09/回帰10/自己テスト11/cmp12/047-smoke13。
047-smokeは一時環境への新依存ヘッダコピー1項目だけを追加し、期待値を保持した。
次はK2の監査結果またはユーザー指定を受けること。Lの仕様作成・記事・公開・コミットは自動で進めない。
以下の記録は各作業当時の状態を保持する。

## 段階K2・複数行の保存・復元の仕様案（2026-12-02）

K1の最終監査は合格・指摘なしで、8d0c7c0へコミット済み。
ユーザーの依頼でmanual/specs/049-multiline-storage.mdへ12項目の推奨案・比較案を作成した。
新しい直接起動サンプル、8行×各63 byte、本文＋LF形式、lines.txtの既定名、
最大512 byteの新12/13転送ABI、host/VMの2段階load保持を推奨する。shell接続と起動名転送は見送る案。
12項目とDay 49仮番号は未承認。実装・テスト追加・bin生成・記事作成・公開・コミットは行っていない。
ROADMAPのK1監査/コミットとK2案作成の状態を更新し、manual索引/HANDOFFへ参照先を追加した。
既存仕様/コード/テスト/binを保持し、文書の節全体・状態/数値・リンク・差分を照合した。
開始基準wp/codex-k2-spec-start.json、証拠wp/codex-k2-spec-evidence.json、
生ログwp/codex-k2-spec-verification.log、報告wp/codex-completion-report.md。
次はユーザー判断。以下の記録の未着手/監査待ち/仮番号等は各作業時点の履歴として保持する。

## Day 48・メモリ内の複数行編集K1を実装・検証（2026-12-02）

ユーザーがK1の推奨10項目とDay 48の番号を承認し、実装の継続を指示した。
[仕様](specs/048-multiline-editor.md)を確定し、部品226件を確認してから新multiline-editorへ統合した。
入出力282件と既存Day 47回帰セット・自己テスト・cmp・047-smokeが通過。
別ビルドVM/assembler、Makefile起動入口、monitor復帰・再起動も確認した。
生成物と行操作の検証内容は[解説](test-code-explanations/048-multiline-editor.md)を参照する。
新binは463命令1852 byte＋13文字列323 byte＝2175 byte、末尾の次0x87F<=0x2000。
再アセンブル全byte一致を確認し、旧ソース/テスト/binを開始時ハッシュで保持した。
初回計測はEOF時SPの誤った期待で失敗し、既存停止規約に合わせて修正・再実行した。製品asm/binとケース定義は保持。
開始基準wp/codex-048-start.json（直前の仕様案/文書変更を含む）、
コマンド/終了コードwp/codex-048-evidence.json、生ログwp/codex-048-log-01.txt以降、
報告wp/codex-completion-report.md。部品先行03、対象最終06、別ビルド07、回帰08、自己テスト09、cmp10、047-smoke11。
次は監査結果またはユーザー指定を受けること。K2の仕様作成・実装、記事作成・公開・コミットは自動で進めない。

## 段階K・複数行編集の仕様案（2026-12-02）

ユーザーの依頼によりmanual/specs/048-multiline-editor.mdを作成。
K1のメモリ内編集とK2の保存拡張を分け、8行×各63 byte・固定長スロット・
行番号による表示/挿入/置換/削除・直接起動の新サンプルを推奨案とした。
K1の10項目とDay 48仮番号は未承認。K2の保存形式・転送ABI・名前と起動接続は後段の未決事項。
ROADMAPに仕様案作成済み/未実装を反映し、manual索引とHANDOFFへ参照先を追加した。
既存仕様・実装・テスト・bin・記事は保持。文書のみのためコードテスト・ビルド・再生成は実施せず、
保存後の節全体・関連状態の検索・差分・リンク・開始時ハッシュとサイズを照合した。
開始基準wp/codex-k-spec-start.json、生ログwp/codex-k-spec-verification.log、
証拠wp/codex-k-spec-evidence.json、報告wp/codex-completion-report.md。
次はユーザーの仕様判断。実装・記事作成・公開・コミットは行っていない。

## 実行説明と現在地の集約（2026-12-01）

サンプルの実行・再生成・テスト手順はprograms/README.md、実装の現在地と次の候補はROADMAP.mdのcurrent-statusへ集約した。
トップREADMEを概要とサンプルへの案内に整理し、manual索引・命令追加ガイドライン・HANDOFFの現在地の重複説明を参照へ置き換えた。
トップREADMEの既存Day別アンカーと日付付きの作業履歴を保持し、更新チェックリストに記載先を明記した。
文書の差分・ローカルリンクとアンカー・手順の移動先を確認した。コード・テスト・binは変更せず、コードテストは実行していない。

## Day 47への表記統一（2026-12-01）

ユーザーの明示指示により、名前転送の仕様・解説・README類・技術/記事ROADMAP・HANDOFF・本ログの呼称を従来のDay表記へ統一した。
ファイル名、記事番号、仕様内容、実装は変更していない。文書差分と旧呼称の残存を確認し、文書のみのためコードテストは実施していない。

## 第27回と周辺記録の整理（2026-12-01）

第27回の構成案・本文を作成済み。初稿後にユーザーが地の文を改稿し、指摘したロード順/標準入力EOFの説明2か所を修正済み。13個のコードブロックは保持している。
現在の本文照合はwp/codex-article27-review-result.jsonとwp/codex-article27-review-fix-evidence.json。初稿の7932字/タイトル追加後7979字は当時の測定で、改稿後の現在値として扱わない。
第26回の結びは明示依頼で第27回への内部リンク付きに更新した。公開設定と画像プロンプトは第27回構成案に記録済みで、本文にはユーザー追加の画像参照がある。公開状態は確認していない。
Jの実装は最終監査合格・818202fへコミットしpush済み。K〜Nは未着手、残り8〜12記事の概算は技術/記事ROADMAPへ記録した。
次は記事確認結果またはユーザー指定を受けること。Kの仕様案作成・公開・コミットへは自動で進まない。
文書のみを整理し、コードテスト・ビルド・bin再生成は行っていない。整理記録はwp/codex-peripheral-docs-evidence.json、確認一覧はwp/codex-completion-report.md。
以下の完了記録は各作業時点の履歴を保持する。

## Day 47・名前転送の部品確認・VM統合・入出力検証（2026-12-01）

ユーザーが推奨12項目を承認して継続を指示した。開始HEADは0a29aa820b60fe84917504be627dd78bf06e9d5a。
開始前のROADMAP/HANDOFF/manual索引/WORKLOGと未追跡047案の変更はwp/codex-047-start.jsonへ保存して区別した。
ロード16・名前88ケースを先行確認してSYSCALL 11へ統合し、同じ部品とVM経由37ケースが通過。
新argument-shell/editorの入出力445ケースを確認した（直接157・shell経由156・起動名52・shell52・起動復帰28）。
起動名を子0xB00へコピーし子R0で示す。起動名はsave/loadの既定名となり、空名/直接起動はline.txt。
本文は空で、自動load/saveは行わず、明示別名はその操作だけ。新入口は最大0xB00 byte、旧6/8等の規約を保持する。
新shell1303 byte（254命令・14文字列）、新editor1648 byte（310命令・18文字列）。両binとrun-childの再アセンブル一致、本文一致を確認。
既存回帰は開始時01と統合後10で通過。対象最終09、自己テスト12、既存cmp13、別ビルドVM/Makefile入口は16で通過。
04/05の新asm非対応ADD/MOVは既存構文で修正し06で生成。07の表示名重複は長さで区別した。
08のfetch失敗用プログラムがjump先検査で停止したため、末尾へ命令を書いて次fetchを失敗させる入力と診断先へ訂正した。
11/14の確認用一時環境に依存ソースを補い15で通過し、16では表示コマンドも実行内容と一致させた。新テストケースの追加・削除はない。
製品コードは対象テスト09以降変更していない。旧サンプル・旧テスト・small-asm/writer・a.txt/b.txtは開始時SHA-256を保持した。
README類・命令一覧・仕様/解説・HANDOFF/本ログを更新。ROADMAPと記事は変更せず、公開・コミットも行っていない。
開始基準wp/codex-047-start.json、コマンド/終了コードwp/codex-047-evidence.json、生ログwp/codex-047-log-01.txt以降、報告wp/codex-completion-report.md。
Day 46の過去記述の判断待ちは継続し、本文を変更していない。

## 段階J・shellからeditorへの名前転送の仕様案（2026-12-01）

再開指示に従いmanual/specs/047-editor-name-transfer.mdへ12項目の未承認案・比較案・検証条件を作成した。
新argument-shell/editor、SYSCALL 11、名前用32 byteの親子コピーと子R0、起動名を既定名にした明示save/loadを推奨する。
自動loadはせず、本文は空から開始。欠落ファイルは明示loadで失敗して続行する案。旧サンプル・既存syscallは保持する。
HANDOFFとmanual索引へ判断待ちの案内を追加した。仕様承認・実装・記事作成・公開・コミットは行っていない。
文書のみのためコードテスト・ビルド・bin再生成は実施せず、差分・リンク・現行生成物の数値・開始時ハッシュを照合した。
開始基準wp/codex-j-spec-start.json、照合wp/codex-j-spec-verification.log、証拠wp/codex-j-spec-evidence.json、報告wp/codex-completion-report.md。
以下のDay 46過去記述はユーザー判断待ちのため変更していない。

## Day 46名前付き保存の部品確認・VM統合・入出力検証（2026-11-24）

ユーザーの継続指示を仕様案046の推奨案一式の承認として反映した。開始HEADはbdf954a5c8311b15bc8de89957c02f8c64b36bb5、文書・046案は前作業からの未コミット分。
名前付き保存部品を新規152ケースで確認後、VMの9/10へ統合し同じ152ケースを通過。新named-editorの入出力157ケースを確認した。
新binは296命令1184 byte＋16文字列366 byte＝1550 byte、末尾の次0x60E<=0x800。本文0〜63 byte、名前1〜31 byte、既定line.txt、直接上書き・load失敗時保持。
最初のbuild[6]はhelp文字列1行の長さで失敗。表示を変えず2文字列に分割して[7]で生成した。
I/O[8]ではコマンド自体を切り詰める入力にファイル操作失敗を期待したテスト入力の誤りを、名前が残る入力へ修正。期待値は維持し、切れたコマンドのUnknown commandを独立1ケース追加（予定156→157）。[9]で全件通過。
既存回帰[1]は新header作成前から実行開始（headerは未統合）、統合後回帰[10]も通過。自己テスト[12]・既存cmp[13]、別ビルドVM[14/15]、通常入口・再アセンブル一致を確認。
新asmのread_lineコメントを修正し[11]でbinを再生成（byteは同じ）、[15]で再アセンブル一致を確認した。
旧ソース・旧テスト・旧サンプル89ファイルの開始時SHA-256と第25回本文を保持。旧shellのedit起動先は変更なし。
README類・命令一覧・仕様・解説・両ROADMAP・HANDOFFへ実測を反映。原稿作成・公開・コミット、段階Jは未実施。
開始基準wp/codex-day46-start.json、生ログwp/codex-day46-log-01.txt以降、コマンド・終了コード・全文wp/codex-day46-evidence.json、報告wp/codex-completion-report.md。

## 進行方針承認・Day 46名前付き保存の仕様案（2026-11-24）

ユーザーがROADMAPの進行方針I〜Nを承認し、最初の段階Iの仕様案作成へ進んだ。
開始HEADはbdf954a5c8311b15bc8de89957c02f8c64b36bb5。開始時のROADMAP/HANDOFF/WORKLOGの差分とgit管理外の記事ROADMAPは、前の整理作業からの継続分。
ROADMAPと記事ROADMAPを進行方針承認済みへ更新。個別仕様は未承認と明記した。
manual/specs/046-named-line-storage.mdに11の判断事項・推奨案・別案・操作例・呼び出しと配置の案・承認後の検証条件を作成した。
旧editorを保持し、新named-editorを直接起動する案。名前なしはline.txt、名前付きは新9/10でR0に本文、R1に名前を渡す案。
名前制限・直接上書き・長すぎる行やNULの拒否を含む全具体案はユーザー判断待ち。
HANDOFFとmanual索引へ作成済み仕様案を案内し、再作成せず判断を待つ段階を明記した。
文書のみでコード・既存仕様・記事本文・テスト・binは変更せず、コードテスト・ビルド・再生成も行っていない。
開始基準wp/codex-day46-spec-start.json、確認生ログwp/codex-day46-spec-verification.log、証拠wp/codex-day46-spec-evidence.json、報告wp/codex-completion-report.md。

## 第25回と実装を照合したROADMAP整理（2026-11-24）

ユーザーの依頼でarticles/unix-cafe-handmade-vm-25.txtと現行のshell/editor・host側保存/起動処理を照合した。
開始HEADはbdf954a5c8311b15bc8de89957c02f8c64b36bb5、開始時のgit statusは変更なし。
固定editor起動、独立した親子メモリ、固定line.txtへの1行保存という現在地は本文と一致し、本文末尾は次の機能を確約していない。
技術ROADMAPと記事ROADMAPへ、名前付き保存、shellからの名前転送、複数行、仮想ディスク・自作FS、VM上のOSサービス、画面編集の順の未承認案を記録した。
OSの土台を先に育てる別案と、host側サービスからVM側へ責務を移す際の設計課題も記載した。記事番号とDay番号の先行割当てはしていない。
HANDOFFは次回の第一候補をeditor内の名前付きsave/loadの仕様案作成とし、対象と未決事項、後段へ回す事項を明記した。
新機能の仕様承認・実装は行わず、既存仕様カードと第25回本文は変更していない。
文書の差分・リンク・数値と開始時ハッシュの保持を確認した。文書のみのためコードテスト・ビルド・bin再生成は実施していない。
開始状態はwp/codex-roadmap-20261124-start.json、確認記録はwp/codex-roadmap-20261124-evidence.json、報告はwp/codex-completion-report.md。

## Day 31: monitor mode

追加:

```text
manual/specs/031-monitor-mode.md
manual/test-code-explanations/031-monitor-mode.md
```

更新:

```text
notes/vm.c
Makefile
README.md
manual/HANDOFF.md
manual/README.md
manual/WORKLOG.md
```

確認結果:

```text
make test-monitor
```

```text
Welcome to Handmade VM
>A
CPU halted.
>Type a word, then Enter
>You typed: help
CPU halted.
>Goodbye from Handmade VM
```

内蔵テストは `./handmade-vm --self-test` に移した。

## Day 30: line-buffer sample program

追加:

```text
programs/line-buffer.bin
tools/write-line-buffer-bin.c
manual/specs/030-line-buffer.md
manual/test-code-explanations/030-line-buffer.md
```

更新:

```text
Makefile
README.md
programs/README.md
manual/HANDOFF.md
manual/README.md
manual/WORKLOG.md
ROADMAP.md
```

確認結果:

```text
make test-line-buffer
```

```text
Type a word, then Enter
>You typed: help
CPU halted.
```

## Day 26: prompt-echo sample program

追加:

```text
programs/prompt-echo.asm
programs/prompt-echo.bin
manual/specs/026-prompt-echo.md
manual/test-code-explanations/026-prompt-echo.md
```

## Day 28: command-loop sample program

追加:

```text
programs/command-loop.asm
programs/command-loop.bin
manual/specs/028-command-loop.md
manual/test-code-explanations/028-command-loop.md
manual/specs/029-syscall-print-char-raw.md
articles/2026-09-25-vm-command-loop-028-outline.md
```

更新:

```text
notes/vm.c
README.md
programs/README.md
manual/HANDOFF.md
manual/README.md
manual/instruction-types.md
manual/WORKLOG.md
articles/ROADMAP.md
```

確認結果:

```text
make test
```

```text
>H
>?
>CPU halted.
```

更新:

```text
README.md
programs/README.md
manual/HANDOFF.md
manual/README.md
manual/WORKLOG.md
ROADMAP.md
manual/NEXT_INSTRUCTION_GUIDELINES.md
```

確認結果:

```text
printf A | /tmp/handmade-vm programs/prompt-echo.bin
```

```text
>
A
CPU halted.
```

## Day 24: SYSCALL read_char

追加:

```text
manual/specs/024-syscall-read-char.md
notes/024-syscall-read-char-test.c
manual/test-code-explanations/024-syscall-read-char-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/HANDOFF.md
README.md
ROADMAP.md
manual/DOC_UPDATE_CHECKLIST.md
manual/NEXT_INSTRUCTION_GUIDELINES.md
notes/vm.c
```

確認結果:

```text
A
CPU halted.
SYSCALL read_char test passed.
```

`notes/vm.c`:

```text
A
VM flow complete.
CPU halted.
```

## Day 25: echo-char sample program

追加:

```text
programs/echo-char.asm
programs/echo-char.bin
manual/specs/025-echo-char.md
manual/test-code-explanations/025-echo-char.md
```

更新:

```text
README.md
programs/README.md
manual/HANDOFF.md
manual/README.md
```

確認結果:

```text
printf A | /tmp/handmade-vm programs/echo-char.bin
```

```text
A
CPU halted.
```

```text
A
CPU halted.
```

## Day 10: LDDI

追加:

```text
manual/specs/010-lddi.md
notes/010-lddi-test.c
manual/test-code-explanations/010-lddi-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R0=0x12345678
LDDI test passed.
```

`notes/vm.c`:

```text
A
CPU halted.
```

## Day 11: STDI

追加:

```text
manual/specs/011-stdi.md
notes/011-stdi-test.c
manual/test-code-explanations/011-stdi-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R0=0x12345678
memory[0x10..0x13]=12 34 56 78
STDI test passed.
```

`notes/vm.c`:

```text
A
CPU halted.
```

## Day 12: INC / DEC

追加:

```text
manual/specs/012-inc-dec.md
notes/012-inc-dec-test.c
manual/test-code-explanations/012-inc-dec-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R0=0x00000011
R1=0x0000000F
INC/DEC test passed.
```

`notes/vm.c`:

```text
A
CPU halted.
```

## Day 13: MOV

追加:

```text
manual/specs/013-mov.md
notes/013-mov-test.c
manual/test-code-explanations/013-mov-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R0=0x00012345
R2=0x00012345
MOV test passed.
```

`notes/vm.c`:

```text
A
CPU halted.
```

## Day 14: PUSH

追加:

```text
manual/specs/014-push.md
notes/014-push-test.c
manual/test-code-explanations/014-push-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R0=0x12345678
SP=0x000FFFFC
memory[SP..SP+3]=12 34 56 78
PUSH test passed.
```

`notes/vm.c`:

```text
A
CPU halted.
```

## Day 15: POP

追加:

```text
manual/specs/015-pop.md
notes/015-pop-test.c
manual/test-code-explanations/015-pop-test.md
```

更新:

```text
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
R1=0x12345678
SP=0x00100000
POP test passed.
```

## Day 16-20: Arithmetic And Control Flow

対象:

```text
Day 16: ADD / SUB
Day 17: CMP / zero flag
Day 18: JUMP / JZ
Day 19: JNZ
Day 20: CALLI / RET
```

追加:

```text
manual/specs/016-add-sub.md
manual/specs/017-cmp.md
manual/specs/018-jump-jz.md
manual/specs/019-jnz.md
manual/specs/020-calli-ret.md

notes/016-add-sub-test.c
notes/017-cmp-test.c
notes/018-jump-jz-test.c
notes/019-jnz-test.c
notes/020-calli-ret-test.c

manual/test-code-explanations/016-add-sub-test.md
manual/test-code-explanations/017-cmp-test.md
manual/test-code-explanations/018-jump-jz-test.md
manual/test-code-explanations/019-jnz-test.md
manual/test-code-explanations/020-calli-ret-test.md
```

更新:

```text
HANDWRITING_GUIDE.md
manual/instruction-types.md
manual/README.md
manual/reference/instruction-fields.md
README.md
notes/vm.c
```

確認結果:

```text
notes/*-test.c と notes/vm.c をすべて cc でコンパイル・実行
結果: all ok
```

`notes/vm.c`:

```text
A
VM flow complete.
CPU halted.
```

## Day 21: Binary Loader

追加:

```text
manual/specs/021-binary-loader.md
notes/021-binary-loader-test.c
manual/test-code-explanations/021-binary-loader-test.md
```

更新:

```text
README.md
manual/README.md
manual/instruction-types.md
notes/vm.c
```

`notes/vm.c` は、引数なしなら従来の内蔵テストプログラムを実行し、引数ありなら外部バイナリを `memory[0]` から読み込んで実行する。

確認結果:

```text
cc notes/021-binary-loader-test.c -o /tmp/021-binary-loader-test
/tmp/021-binary-loader-test

inst0=0x40000041
inst1=0x60000000
inst2=0x01000000
binary loader test passed.
```

```text
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm /tmp/021-program.bin

A
CPU halted.
```

## programs/hello.bin

外部バイナリローダーをリポジトリ内の実ファイルで確認できるように追加。

```text
programs/README.md
programs/hello.bin
```

`programs/hello.bin` の中身:

```text
40 00 00 41
60 00 00 00
01 00 00 00
```

対応する命令:

```asm
MOVI R0, 65
SYSCALL 0
HALT
```

確認結果:

```text
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm programs/hello.bin

A
CPU halted.
```

## Day 22: Hello Binary Writer

`programs/hello.bin` を再生成できる小さな作成ツールを追加。

```text
tools/write-hello-bin.c
manual/specs/022-hello-binary-writer.md
manual/test-code-explanations/022-hello-binary-writer.md
```

更新:

```text
README.md
manual/README.md
programs/README.md
```

確認結果:

```text
cc tools/write-hello-bin.c -o /tmp/write-hello-bin
/tmp/write-hello-bin

wrote programs/hello.bin
```

```text
xxd programs/hello.bin

00000000: 4000 0041 6000 0000 0100 0000            @..A`.......
```

```text
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm programs/hello.bin

A
CPU halted.
```

## Day 23: Small Assembler

最小限のアセンブリ表記から外部バイナリを生成する小さな作成ツールを追加。

```text
tools/small-asm.c
programs/hello.asm
manual/specs/023-small-asm.md
manual/test-code-explanations/023-small-asm.md
```

更新:

```text
README.md
manual/README.md
manual/instruction-types.md
programs/README.md
```

`tools/small-asm.c` が最初に扱う命令:

```asm
MOVI R0, 65
SYSCALL 0
HALT
```

確認結果:

```text
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/hello.asm /tmp/hello-small-asm.bin

assembled 3 instructions to /tmp/hello-small-asm.bin
```

```text
xxd /tmp/hello-small-asm.bin

00000000: 4000 0041 6000 0000 0100 0000            @..A`.......
```

```text
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm /tmp/hello-small-asm.bin

A
CPU halted.
```


## Day 35: 複数文字コマンドのループ

`tools/write-word-command-loop-bin.c` と `programs/word-command-loop.bin` を追加。help / unknown後はJUMPで先頭へ戻り、quitでHALTする。read_lineは63 byteを保存後もLFまで消費する。CRを無視しCRLFに対応（CR単独は非対応）。VM本体とDay 34のサンプルは変更なし。

仕様カード、解説、Makefile、README類、HANDOFFを更新。`make test-word-command-loop` で26ケースの標準出力・標準エラー・終了コードを照合。境界入力、EOF、1,000回のhelp、monitor復帰を含む。既存hello.binとsmall-asmによる再生成版も `A` / `CPU halted.` を確認。記事14は参照のみ。


## Day 36: echoコマンド（2026-10-22）

仕様カードで、echoと完全一致した後にText>で次の1行を読み、表示してCommand>へ戻る動作を決定。`tools/write-echo-command-bin.c`、`programs/echo-command.bin`、`tools/test-echo-command.py`を追加。入力・比較ルーチンを再利用し、同じ入力バッファへ本文を書きます。本文のquitは終了命令になりません。改行はSYSCALL 3で出力します。

`make test-echo-command`で54ケース成功。VM本体とDay 35の実装は変更なし。仕様、解説、Makefile、README類、HANDOFF、記事ROADMAPを更新。第16回の構成案・WordPress形式の本文を作成し、実行例とブロック対応を照合。記事はgit管理外の未公開下書きです。次はDay 37・第17回のsmall-asm命令対応拡張の仕様決め。


## Day 37: small-asmの命令対応拡張（2026-10-23）

Day 36 writerと照合し、不足していたLDB / STB / INC / CALLI / RETをsmall-asmへ追加。仕様カードで角括弧、R0〜R7、20bit即値、エラーと既存字句規則の継承を決定。14命令のasm-memory-callサンプルはメモリへA/Bを書き、同じサブルーチンを2回呼んで表示する。

`make test-small-asm`の59ケースで固定バイト列、境界値、不正入力、既存5サンプル、Day 36 writerの入力・比較ルーチンとの一致、実VM出力を確認。Day 36の54ケース、Day 35の26ケースも回帰確認。VM本体は変更なし。仕様、解説、Makefile、README類、ROADMAP、HANDOFFを更新。第17回の構成案とWordPress形式の本文を作成。記事はgit管理外の未公開下書き。次はDay 38・第18回の固定長命令列のラベル対応の仕様決め。

## Day 38: small-asmのラベル対応（2026-10-26）

- 仕様カード `specs/038-small-asm-labels.md` を作成後、2パスの名前解決を実装。
- 分岐とCALLIの前後参照、重複・未定義診断、入力エラー時の出力保持を追加。
- `programs/asm-label-call.asm` / `.bin` を追加。数値版と同じ56 byte。
- 既存57ケースとラベル44ケース、VM実行、echo 54ケース、コマンドループ26ケース、monitorと内蔵テストを確認。
- 第18回の構成案・WordPress本文を作成（未公開・git管理外）。本文のコード・出力・ブロック対応を確認。
- README、manual索引、programs索引、両ROADMAP、命令追加ガイド、HANDOFFを更新。
- 次はDay 39・第19回に向け、文字列データ・配置指示の最小仕様を決める。


## Day 39: small-asmの文字列・配置（2026-10-27）

仕様カードを先に作成し、ASCIIの.string、終端0、.align 4、MOVIのラベル参照を実装。引用符内の大小文字・記号を保存し、2パスの位置計算をbyte数へ変更。未整列命令と出力上限を検査する。サンプルasm-stringは28 byteでHello, VM!と改行を表示。

既存57ケース、ラベル44ケース、文字列52ケースが通過。ラベルテストのMOVI拒否ケースは受理ケースへ更新。make all/test/monitor、echo 54ケース、word-command-loop 26ケース、self-test、既存helloと再生成hello、xxd、数値版とラベル版のcmpを確認。VM本体とwriterは変更なし。

仕様、解説、Makefile、README類、両ROADMAP、命令追加ガイド、HANDOFFを更新。第19回の構成案・WordPress本文を作成し、コード・出力・ブロック対応を照合。記事はgit管理外の未公開下書き。次はDay 40・第20回に向け、echoの.asm移行、0x500バッファとの関係、絶対配置指示の要否を仕様として決める。

## Day 40: echoの.asm移行（2026-11-01）

配置を調べ、絶対配置指示なしで命令直後へ文字列を並べる仕様を決定。asm-echo-command.asm / .binを追加。70命令280 byte、8文字列141 byteで計421 byte。0x500の入力バッファを維持。

配置テストで参照先8個のMOVI、全文字列、その他の命令一致、バッファとの非重複を確認。既存echoテストに任意のバイナリ引数を加え、writer版54ケース・asm版54ケースが通過。手動入力相当のecho / hello / quit出力とxxdも確認。VM・small-asm・writerの変更なし。

第20回の構成案とWordPress本文を作成（未公開・git管理外）。仕様・解説・利用手順・索引・ロードマップ・再開点を更新。次はDay 41・第21回に向けたコマンドと引数の分割仕様。

## Day 41: コマンド名と本文の分割（2026-11-03）

ユーザー承認の仕様を041-command-arguments.mdに記録。command-arguments.asm / .binを追加し、区切りをNULへ置き換えて本文の位置と区切り有無を保持。先頭・連続空白、空本文、echo単独、help / quitの引数拒否を実装した。VM・small-asm・writer・旧サンプル・既存テストの変更なし。

分割部品14ケースを確認後、コマンドループへ統合して入出力74ケースを確認。112命令448 byte + 8文字列152 byte = 600 byte、バッファ0x500と非重複。

確認済み: `make test-command-split test-command-arguments`、`make test-small-asm test-small-asm-labels test-small-asm-strings`、`make run-asm-string`、`make all test test-monitor test-echo-command test-word-command-loop`、`make test-asm-echo-command`、`./handmade-vm --self-test`、`cmp programs/asm-memory-call.bin programs/asm-label-call.bin`。すべて終了コード0。既存件数57 / 44 / 52 / echo各54 / loop26と旧echo配置照合を維持。xxd・別ビルドVMの実行も確認。

README類・索引・解説・ロードマップ・命令追加ガイド・HANDOFFを更新。第21回の構成案とWordPress本文を作成し、コード・出力・ブロック対応を確認。記事は未公開・git管理外。次はDay 42・第22回に向け、メモリ上の小さな行編集の仕様を決める。保存・画面制御は後へ分ける。


## Day 42: メモリ上の1行編集の仕様整理（2026-11-04）

`wp/codex指示書.md`に従い、HEAD・HANDOFF・機械仕様・Day 41仕様と解説・Makefile・テスト実物・既存生成物を確認。
今回の対象は「仕様決め」とし、会話でユーザーが承認した内容を `specs/042-line-editor.md` に記録した。
入力0x500・編集0x600、63 byteと終端0、set / show、空内容、保存せず終了する動作を定義。
仕様の未決事項は無し。コピー部品のレジスタ規約は次の部品確認前に追記する。

HANDOFFとmanual索引を更新。実装・テストコード・原稿は作成していない。
文書変更のみのためコードのテストは未実行。既存生成物は再生成せず、実物のサイズと配置を読み取り確認した。
完了報告と実行した確認コマンドの証拠は `wp/codex-completion-report.md`（git管理外）に保存する。
次は仕様カードに沿ったコピー部品の確認と最小実装・入出力検証。


## Day 42: コピー部品の確認と最小実装・入出力検証（2026-11-04）

開始HEADは6fde5d0246fe942edcb063511119269b62fe4b77。開始時点でHANDOFF・WORKLOG・manual索引と未追跡の042仕様カードがあり、前回の仕様整理分として保存した。
copy_lineの規約を仕様へ追記し、部品のみのソースで8ケースを確認後、line-editorのコマンドループへ統合した。
set / show、入力と別の編集バッファ、短縮・空内容・終了時の破棄を実装。147命令・10文字列・828 byteを生成。

新規部品8・入出力75、Day 41の14・74、assembler 57・44・52、echo各54、loop26が通過。
HANDOFFの回帰セット全体、VM自己テスト、Day 40配置照合、数値版/ラベル版cmpも終了コード0。
既存のVM本体・small-asm・writer・旧サンプル・旧テストの期待値は維持した。

仕様・解説・Makefile・README類・両ROADMAP・HANDOFFを更新し、第22回の構成案とWordPress本文を作成（未公開・git管理外）。
原稿のコード・数値・表示例・ブロック対応を照合。証拠と生ログはwp/codex-completion-report.md / codex-day42-evidence.json。
次は保存・読み込みの仕様決め。保存・読み込みの実装、公開、コミットは行っていない。


## Day 43: 保存・読み込みの仕様案（2026-11-06）

開始HEADは563bb54ab90db4b4477c485fca1df5eff58edf82、開始時の作業ツリーは変更無し。
HANDOFFの仕様決めの範囲に限り、043-line-storage.mdへ未承認の具体案と選択肢を記録した。
固定名hostファイル、0〜63 byte、save / load、成功・失敗通知、読み込み失敗時の編集内容保持を提案。
直接上書き失敗時の旧ファイル保持は保証しない案として明記し、ユーザー判断へ残した。
コマンド・syscall・配置・検証順序も案であり、仕様を確定したものではない。

HANDOFFとmanual索引を更新。文書のみの変更につきコードのテストは実行していない。
既存テストの実物と生成物サイズ・数値版/ラベル版のbyte一致を読み取り確認した。
VM・asm・テスト・既存生成物・記事は変更していない。報告はwp/codex-completion-report.md。
次はユーザー判断の反映。承認前に部品確認・実装へ進まない。


## Day 43: 保存・読み込みの仕様確定（2026-11-06）

会話でユーザーが推奨案の確定を承認。043カードに承認を反映した。
固定名line.txt・本文0〜63 byte・save / load・syscall 4/5・成功失敗通知・load失敗時の編集内容保持を確定。
直接上書きによるsave途中失敗時は旧ファイルの保持を保証しない扱いも承認済み。
最小仕様の未決事項は無し。仕様の動作内容は提案時から変更していない。
HANDOFF冒頭とmanual索引を確定済み・未実装の現在地に更新。
今回は仕様確定まで。コードテスト・部品確認・実装・生成物再生成・記事作成は未実施。
次は043カードの呼び出し規約に沿った部品確認、その後の統合と入出力検証。
完了報告はwp/codex-completion-report.md。


## Day 43: 保存・読み込みの部品確認・VM統合・入出力検証（2026-11-06）

開始HEADは563bb54ab90db4b4477c485fca1df5eff58edf82。開始時点のHANDOFF・WORKLOG・manual索引・043カードは前回までの未コミット分として保存。
043カードへ共通部品の規約と検証対応を先に追記。部品単体38ケースの通過後、同じheaderをVMのsyscall 4/5へ統合した。
VM経由38ケースでレジスタ・フラグ・SP・fetch後のPC・runningとメモリ全体を照合。
line-storage.asm / .binを追加し、178命令712 byte+17文字列377 byte=1089 byte（末尾の次0x441）を生成。
固定名line.txt、本文0〜63 byte、save / load通知、load失敗時の保持を実装した。

入出力142ケース（Day 42継承75+保存読み込み67）が通過。再起動・monitor・容量・NUL/CR/LF・EOF・UTF-8・1000回反復とファイル本文一致を確認。
再アセンブル一致、HANDOFFの回帰セット、VM自己テスト、Day 40配置照合、数値版/ラベル版cmpも終了コード0。
別ビルドVMとxxdも確認。旧サンプル・旧テスト・small-asm・writerは変更無し。
初回の部品テストではテスト側のmacOS向けmkdtemp宣言と、128 byte読んだ際のEOF確認方法を修正した。失敗ログも監査資料へ保存。
README類・manual索引・命令一覧・仕様/解説・Makefile・HANDOFFを更新。
証拠はwp/codex-completion-report.md / wp/codex-day43-evidence.json。記事作成・公開・コミットは未実施。
次は監査結果の確認。追加機能・記事作成はユーザー指定後。


## Day 43・第23回: ブログ構成案と本文（2026-11-06）

ユーザー報告で実装監査の合格と監査側の全件テスト通過を確認。ログ[19]の指摘は読み取り誤りとして取り下げられた。
ユーザーの明示依頼により、articles/2026-11-06-vm-line-storage-043-outline.mdとarticles/unix-cafe-handmade-vm-23.txtを作成。
WordPressブロック形式の未公開下書き。本文は空白を除く可視文字7972字。
保存/読み込みの操作例から、hostとVMの役割、R0・PC・SP、本文だけの保存形式、失敗時の扱い、部品/VM/入出力の検証へ説明を進めた。
実ソースの抜粋・命令値/位置・サイズ・保存形式・既存生ログと固定期待値による画面例・ブロック対応を確認。
記事ロードマップとHANDOFFを更新し、本文と次の候補をそろえた。コードテストは再実行していない。
コード・テスト・生成物とwp/codex-day43-evidence.jsonの変更無し。第22回までの記事も変更していない。
今回の証拠はwp/codex-day43-article-evidence.json、報告はwp/codex-completion-report.md。
画像生成・公開・コミットは未実施。次の候補は別プログラム起動の仕様決め（未着手）。

## Day 44 別プログラム起動の仕様案（2026-11-11）

再開の指示を受け、[仕様カード](specs/044-program-launch.md)に起動と復帰の案を記録。
推奨案は `run` / `SYSCALL 6` で固定の子バイナリを独立したVM状態へ読み込み、HALTまたは異常停止後に親へ結果を返す方式。
起動方式、コマンドとファイル、呼び出し・終了規約はユーザー判断待ち。
HANDOFFとmanual索引を更新。部品確認・実装・コードテスト・生成物の再生成は仕様確定後に行う。

## Day 44 別プログラム起動の仕様確定（2026-11-11）

2026-11-11、ユーザーが Muse 経由の伝達で推奨案を承認し、[仕様カード](specs/044-program-launch.md)を確定した。
親の `run` / `SYSCALL 6` は固定の `programs/run-child.bin` を独立したVM状態で同期実行する。
子の終了後は親のメモリとスタックを保持し、R0に正常終了0または失敗1を返して `Command>` に戻る。
HANDOFFとmanual索引に確定を反映した。次はロード部品の確認から実装へ進む。
今回は文書の更新まで。コードテストと生成物の再生成は実装時に行う。


## Day 44 別プログラム起動の部品確認・VM統合・入出力検証（2026-11-11）

開始HEADはdaafe23540449c4ca371b94281d93c6bd06048a6。開始時点のHANDOFF・WORKLOG・manual索引・未追跡の044カードは仕様確定と監査対応の未コミット分。
044カードへ部品の規約を記述し、ロード部品13ケースを確認後にsyscall 6へ統合した。
統合後はロード13とVM経由17ケースで親の全メモリ・レジスタ・SP・フラグ・復帰PCと資源解放を確認した。
親program-launcherは191命令764 byte + 20文字列434 byte = 1198 byte（末尾の次0x4AE）。子run-childは3命令12 byte。
新規入出力28と、追加help行付きで継承した保存・編集142ケースが通過。共有入力・line.txt、子の1000回の初期化、失敗後の継続とmonitor復帰を確認。
既存test-line-storageには任意の--launcherを追加し、旧142ケースの期待値を維持した。
最初の新規入出力テストでは再アセンブル元の選択漏れを修正し、失敗ログも保存した。
HANDOFFの回帰セット全体、自己テスト、既存cmp、別ビルドVM、Makefileの通常入口を確認。親子の再アセンブルも一致した。
README類・命令一覧・仕様・解説・HANDOFFを更新。生ログはwp/codex-day44-evidence.json、報告はwp/codex-completion-report.md。
次は実装の監査結果確認。

## Day 44・第24回 別プログラム起動の記事（2026-11-11）

ユーザー報告で再監査は合格・指摘無し。明示依頼でarticles/2026-11-11-vm-program-launch-044-outline.mdとarticles/unix-cafe-handmade-vm-24.txtを作成した。
第23回の説明順とWordPress形式を参照。本文は空白を除く可視文字7570字、見出し10節。
runの操作例から、親子のVM状態、子3命令、syscall 6、親のPCとR0、ロードと終了判定、共有資源、未実行のassert検査へ進めた。
実ソース7か所とbinの実測値、監査済みstdoutと画面例、負の確認5件の証拠、ブロック対応を照合した。
記事ロードマップとHANDOFFを更新。原稿はgit管理外の未公開下書き。コードテストの再実行、生成物の再生成、画像生成、公開、コミットは行っていない。
開始状態と照合結果はwp/codex-day44-article-evidence.json、報告はwp/codex-completion-report.mdへ保存。
次の検討候補はshell / editorの分離。具体的な仕様と着手はユーザー指定に従う。


## Day 45 shell / editor分離の仕様案（2026-11-20）

開始HEADはe189d6b5711a72acc98a66cf194c63c7d3d6eaf3。開始時にHANDOFFの4番の文言変更が未コミットで存在した。
既存の機械仕様・行編集・保存・別プログラム起動の仕様と、program-launcher・VM・ロード部品・関連テストを確認。
manual/specs/045-shell-editor.mdに未承認の推奨案、比較案、未決事項、変更範囲、承認後の検証条件を記録した。
新shellのeditから固定editor.binを同期起動し、編集内容は子だけに保持、line.txtへの保存・読み込みは明示操作とする案。
既存のSYSCALL 6と未実装7の負のテストを変えずに済むSYSCALL 8を推奨。番号を含む新規仕様はユーザー判断待ち。
HANDOFFとmanual索引を更新。コード・テスト・生成物・記事は変更せず、コードテストと生成物の再生成は実施しない。
文書・リンク・差分を確認し、監査用報告をwp/codex-completion-report.mdへ保存する。
次はユーザー判断を仕様カードへ反映すること。承認前に実装へ進まない。


## Day 45 shell / editor分離の実装・検証（2026-11-20）

開始HEADはe189d6b5711a72acc98a66cf194c63c7d3d6eaf3。開始時はHANDOFF・manual索引・WORKLOGと未追跡045カードが仕様案作成の未コミット分。
会話で推奨案が承認され、継続指示を受けて045カードへ承認・部品規約を反映した。
Day 44回帰セットの実行[1]はコード変更前に実施。自己テスト・cmpの実行[3]（開始09:45:19）は部品notes/program-launch.hの変更（09:44:43）の後・handmade-vmの再ビルド（09:45:20）の前に実施した。[3]のself-testは変更前のバイナリで動いており、結果への影響はない。これらの確認の生ログをwp/codex-day45-evidence.jsonに記録した。
固定editor用ロードを14ケースで部品確認後、VMのSYSCALL 8へ統合。ロード14・VM経由20ケースが通過した。
新shell/editorを生成し、新規入出力265ケース（shell49、editor直接94、shell経由94、起動・復帰28）が通過。
最初の新規I/O検査ではテスト用asmの未対応PUSHを対応済みCALLIによるスタック変更へ修正。失敗ログも保存した。
失敗した実行[5]と成功した実行[6]の間に、tools/test-shell-editor.pyへout of range fetchのケースを1件追加した。この追加によりlaunchは27件から28件、合計は264件から265件となった。
shellは139命令556 byte + 14文字列271 byte = 827 byte、editorは157命令628 byte + 15文字列337 byte = 965 byte。
編集内容は子だけに保持、起動時は空、固定line.txtへの明示save/load、quitでshell復帰を確認。
子の1000回の初期化、失敗後の継続、親状態保持、子の6/8拒否、共有入力・EOF、monitor復帰を検査した。
新shell/editor/旧run-childの再アセンブル一致、保存本文一致、旧サンプルの開始時byte保持を確認。
Day 44回帰セット全体、VM自己テスト、既存cmp、別ビルドVM、Makefileの通常入口も通過。
README類・命令一覧・仕様・解説・HANDOFFを更新。記事・公開・コミットは行っていない。
開始状態はwp/codex-day45-start.json、生ログはwp/codex-day45-evidence.json、報告はwp/codex-completion-report.md。
次は監査結果の確認。


## Day 45・第25回 shell / editor分離の記事（2026-11-20）

開始HEADは2fbf775800768615aa70ea94e5007c2287e35e84、開始時git statusは変更なし。
ユーザーの明示依頼でarticles/2026-11-20-vm-shell-editor-045-outline.mdとarticles/unix-cafe-handmade-vm-25.txtを作成した。
第24回の既存形式を参照し、edit→set/show→save→quit→再起動→loadから、担当するコマンド、親子のメモリ、PC、SYSCALL 8と共通起動処理へ進む構成。
本文は空白を除く可視文字7948字、見出し10節。現行ソース7か所の連続抜粋とbinの命令位置・配置・サイズ、画面例2件の固定期待値、実装時の成功ログ、WordPressブロック対応を照合した。
ロード14・VM20・I/O265は実装時の記録に基づく。記事作成でコードテスト・ビルド・再生成は実行せず、実装・旧テスト・旧bin・過去原稿と実装証拠JSONは保持した。
記事ロードマップのDay 44/第24回の現在地をDay 45/第25回へ置換し、完了済みHを次候補から外した。HANDOFFの第24回案内は第25回の本文・構成案・証拠への案内に更新した。
記事はgit管理外の未公開下書き。画像生成、公開、コミット、次の機能の仕様作成は行っていない。
開始状態はwp/codex-day45-article-start.json、記事確認はwp/codex-day45-article-evidence.json、報告はwp/codex-completion-report.md。
