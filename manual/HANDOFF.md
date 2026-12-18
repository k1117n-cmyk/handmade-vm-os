# 作業再開メモ

過去の作業ログは [WORKLOG.md](WORKLOG.md) を参照してください。

## 再開時の段取り（最初に読む）

ユーザーが依頼した範囲を基準に作業する。ROADMAPの次の候補や、下記の過去記録だけを根拠に、新たな仕様案作成・実装へ自動で進まない。仕様案作成を依頼された場合は案の完成まで進め、実装にユーザー判断が必要な事項は確定前に確認する。停止条件の境界は[Codex指示書 第4節](../wp/指示書/codex指示書.md#4-止まる条件)を参照する。

1. `git status --short`で作業ツリーを確認する。
2. [ROADMAPの現在地](../ROADMAP.md#current-status)で完了範囲と次の候補を確認し、完了した仕様作成・実装・記事作成を繰り返さない。
3. 下記の日付付き記録から、対象作業の成果物・検証ログを確認する。過去の「次」は各記録時点の状態であり、現在の進行方針はROADMAPを参照する。
4. 新たな仕様作成・実装・記事編集・公開・コミットは、その作業の依頼範囲に従う。

## Day 53・第35回の改稿と技術レビュー指摘の修正（2026-12-18）

[第35回の現行原稿](../articles/unix-cafe-handmade-vm-35.txt)はClaudeによる初読者向けの改稿版で、可視29,855字・h2見出し9件・205ブロック。改稿直後は29,221字・204ブロックで、字数と構成はユーザーが了承した。改稿版の技術レビュー（条件付き合格）の指摘7点と同種の5か所を修正済み。[構成案](../articles/2026-12-18-vm-disk-save-recovery-053-outline.md)の見出しは本文に合わせた。改稿元 `article35.src`、生成スクリプト、検証スクリプト、修正前の退避版、Claudeの再実演ログ、記録4ファイルの更新前の退避は `wp/claude-article35-rewrite-20261218/`。記事中の実演出力は `wp/codex-article35-body-20261218/` の記録をそのまま使う。同日の再レビューで合格・指摘無しとなり、技術レビューは完了。原稿の追加修正は不要。次はWordPress実画面の確認（表・長いコードブロックのスマートフォン表示を含む）と公開で、ユーザー担当。下の2節の字数・ブロック数は改稿前の実績。

## Day 53・第35回の本文レビュー指摘を修正（2026-12-18）

[第35回の現行原稿](../articles/unix-cafe-handmade-vm-35.txt)は可視20,178字・9節・186ブロック。条件付き合格の監査で指摘された3点（METAの戻り値とRELEASEの区別、8,256 byteの記録を媒体名にした場合のhost長さ検査、Save uncertain.時のUse records to inspect.）を修正した。4段落の差分と他の182ブロック・全見出し・コード例の一致を確認。証拠は `wp/codex-article35-review1-20261218/`。前回記事リンクと本文字数はユーザー判断。再監査・WordPress実画面確認・公開は未実施。

## Day 53・第35回の本文作成後の再開（2026-12-18）

[第35回のWordPress用本文](../articles/unix-cafe-handmade-vm-35.txt)は可視20,014字・h2見出し9件・186ブロック。元原稿・生成スクリプト・正常保存と媒体欠落の実演・独立記録照合は `wp/codex-article35-body-20261218/`。本文のレビューとWordPress実画面確認・公開は未実施。記事の進行は[記事ROADMAP](../articles/ROADMAP.md#l-article-plan)を参照。

## Day 53・第35回の構成案から再開（2026-12-18）

[第35回の構成案](../articles/2026-12-18-vm-disk-save-recovery-053-outline.md)を参照。全9節・約15,000字の方針で、本文記録→媒体作業コピー→FS更新→媒体確定と主結果・補足の理由を扱う。本文作成時は正常保存の3記録を実媒体と全byte照合し、媒体欠落で本文記録が残る例を別ディレクトリで確認する。故障注入は既存検証と対応付ける。開始基準と照合記録は `wp/codex-article35-outline-20261218/`。記事進行は[記事ROADMAP](../articles/ROADMAP.md#l-article-plan)を参照。

以下は各作業時点の記録として保持する。

## 第32回本文の技術説明3点を修正（2026-12-09）

依頼原文「では今指摘があった部分を修正してください」。作業種別は記事の局所修正。
2026-12-09、第32回本文の技術レビュー3件を修正。対象は最小空きの確定時点（275行）、条件分岐JZ/JNZの限定（518行）、再検査するコマンドと失敗時の復帰先（775行）の3段落のみ。ユーザーが初心者向けに書き直した本文の現状は可視18,181字・160ブロック・10節・9コード抜粋。コード・画面例・WordPress構文は修正前と同一。初回作成時の7,998字等の履歴は保持し、最新状態を本記録に追記した。差分・保存前コピー・確認結果はwp/codex-article32-three-fixes-20261209/。ビルド・VM再実行・回帰・リンク追加・公開・コミットは行っていない。

## 第32回用コードのGitHub公開（2026-12-09）

依頼原文「では32回の記事に必要なコードをpushしてください」。作業種別はコミット・公開（既存コミットのpush）。GitHub mainの実値c8f1d3bを確認し、Day 52仕様63be8b4と実装20f066eの2コミットを、送信元20f066e6d2eeca8cc4f4374fac177469ce16aea6に固定して通常pushした。push後のgit ls-remoteでも同じSHAを確認。Day 53以降と未コミット文書は送っていない。
送信版そのもののgit archiveを隔離して本文のmake 3ターゲットをビルド。10セッションで保存・再起動・削除、満杯・上書き・再利用と一覧順、短い本文への上書き、拒否と空行を実行し、全stdout・stderr・終了コード・媒体全8,192 byteを照合。再生成bin12,803 byteは既存と全byte一致。通常回帰は再実行していない。
開始状態・送信計画・git archiveのhash・ビルド/実行ログ・各媒体・pushとリモート確認結果はwp/codex-article32-push-20261209/、報告はwp/codex-completion-report.md。ローカルHEADはfe1162c0252f7723e3ed80868fc908c57767ea00のまま。既存の未コミット本文作成記録は保持し、この公開記録を追記した。記事・構成案・記事ROADMAP・元媒体・binは変更していない。
Day 52のコード公開条件は満たした。第32回本文のGitHubリンク段落を戻すかどうかの判断・編集は未実施であり、公開準備の残作業として保持する。今回の依頼はコードpushのため本文編集・WordPress公開・新規コミットは行っていない。

## 第32回のWordPress用本文作成（2026-12-09）

依頼原文「では第32回のブログ記事の作成をお願いします。前回の記事は/Users/noi/wp/handmade-vm-roadmap/articles/unix-cafe-handmade-vm-31.txt です。」。作業種別は記事。合格済み構成案に沿い、articles/unix-cafe-handmade-vm-32.txtを前回と同じWordPressブロック形式で新規作成。可視7,998字、10節、94ブロック、実ソース5抜粋。本文作成済み・未公開。
隔離コピーでmakeの3ターゲットをビルドし、現行assemblerの再生成bin12,803 byteが既存と全byte一致。通常VMで10セッションを実行し、保存・再起動・削除、8件満杯・同名上書き・削除後の再利用と一覧順、短い本文への上書き、入力拒否、空行、表示拒否・padding拒否を確認。実stdout・stderr・終了コード・各セッション後の媒体全8,192 byteを照合した。画面例は実入力と出力に基づき入力echoを付加。通常回帰3,780/2,223/128件は再実行していない。
開始HEADはfe1162c0252f7723e3ed80868fc908c57767ea00、statusは既存day49-demo.txtのみ。本文の作成前不在、既存文書コピー・保護対象hashはwp/codex-article32-body-20261209/start.json。本文・構成案・記事ROADMAP・HANDOFF・WORKLOGと完了報告を更新。コード・元のbin/媒体・旧記事は保持。ビルド/実行・静的検証の記録は同フォルダ、報告はwp/codex-completion-report.md。
画像生成・WordPress実画面確認・push・公開・コミットは未実施。Day 52コードの公開リポジトリ反映は記事公開前の条件。次の作業はユーザーの依頼範囲に従う。Day 53完成を前提にせず、実装の現在地はROADMAPを参照する。
2026-12-09の監査追記: 第32回本文では、第30・31回にあるGitHubへのソース案内リンク段落を省いた。Day 52が未pushであるという手元の記録（ローカルorigin/mainに同実装を含まない）に基づき、読者を未反映のコードへ案内しないため。リモートの現在値は照会していない。公開前の残作業は「Day 52のコードを公開した後に、リンク段落を戻すかどうか決める」。今回の修正は記録のみで、本文の分量・書き方・コード・媒体は変更しない。証拠はwp/codex-article32-body-link-record-20261209/。

## Day 52・監査合格と終了点（2026-12-03）

ユーザーから最終監査合格・指摘なしと報告され、コミットして終了する指示を受けた。
監査済みの変更19ファイル（本終了記録を含む）をコミットする。
052はA′、ラベル上限1024、asm正本の構成で実装/検証/監査まで完了。053は未着手。
次回は053の詳細仕様の検討から。記事は053の実装/検証/監査後の方針を保持する。
既存day49-demo.txt、disk.img、articles/、wp/の記録はコミット対象に含めない。
開始wp/codex-052-close-final-start.json、終了ログwp/codex-052-close-final.log、結果wp/codex-completion-report.md。

## Day 52・A′とラベル上限拡張への修正（2026-12-03）

ユーザーが「A」はA′の意図だったと訂正し、ラベル上限を増やす方向を指定した。
038/052仕様を先に更新し、上限を256→1024、検索を単一入口R0一致/R3最小空き・R2保持へ変更。
fs-console.asmを名前付き分岐の正本へ戻し、未コミットのtools/write-fs-console-source.pyを撤去した。
assemblerの257定義ケースは受理へ変更し、1024定義の前後参照と1025定義の拒否を検査。計46件通過。
新部品3,780・複製部品2,223・統合128ケース、既存回帰・独立ビルド・自己テストを確認。
binは3,054命令・25文字列・12,803 byte、末尾の次0x3203。最大CALLI3段・最小SP0xFFFF4を保持。
現在のasm/bin、旧生成元、文書と報告を保存前コピーへ残した。旧051とdisk.imgは開始SHA256一致。
G1は上限拡張方式への変更で対応し、G5のアンカー修正は保持。次は本修正の監査。053/記事/公開/コミットは未実施。
開始wp/codex-052-labels-start.json、保存前wp/codex-052-labels-before/、実装前仕様wp/codex-052-labels-spec-first/、
コマンド台帳wp/codex-052-labels-execution.json、生ログwp/codex-052-labels-*.log、測定wp/codex-052-labels-measurements.json、
報告wp/codex-completion-report.md。過去記録の案A/数値生成方式は各作業時点の記録として保持する。

## Day 52・監査指摘G1/G5への対応（2026-12-03）

監査判定は不合格。G1は256ラベル制限への対処をユーザー判断前に決めたこと、G5はREADMEアンカーの不揃い。
G5はトップREADMEのDay52行とprograms/READMEの見出しリンクを既存形式へ揃え、仕様/解説の参照も更新した。
G1の現行生成方式の追認可否と、案A/案A′の意図確認はユーザーへ提示中。回答前に製作方法を規約化しない。
現行方式を無条件に付随作業として扱った完了報告を訂正し、全体は未完了として記録する。
コード・bin・生成元・旧媒体はこの対応では変更しない。文書のみのためテスト再実行なし。
開始wp/codex-052-audit-g1-g5-start.json、保存前wp/codex-052-audit-g1-g5-before/、
編集/確認wp/codex-052-audit-g1-g5.py、ログwp/codex-052-audit-g1-g5.log、結果wp/codex-completion-report.md。

## Day 52・名前付きFS実装と検証（2026-12-03）

ユーザーの「Aで進めてください」を、通常入口とR2保持内部入口の案Aとして反映した。案A′は採用していない。
052 D1/D3/D6/D8を実装前に更新し、公開put/get/removeと新fs-consoleを実装した。
部品3,751→3,776→最終3,780ケース、複製051部品2,223ケース、統合128ケース通過。
最初の部品組立で256ラベル上限に当たり、assemblerを変更せず生成元で新内部分岐を数値に解決した。
生成物は3,068命令・25文字列・12,859 byte、末尾の次0x323B。最大CALLI3段・最小SP0xFFFF4。
R2保持は任意32bit値と各命令後を検査。旧051との差はdirectory R2→R0/mount R2→R3の置換のみ。
既存回帰、自己テスト、既存cmp、047/049-smoke、独立ビルド・再アセンブル一致を確認した。
旧fs-inspect.asm/.binと既存disk.imgは開始SHA256一致。媒体初期化は隔離した使い捨て媒体のみ。
次は本実装の監査。053・記事作成・公開・コミットは実施していない。記事は053実装/検証/監査後の方針を保持する。
開始基準wp/codex-052-start.json、実装前仕様wp/codex-052-spec-before-implementation.mdと同.diff、
コマンド/終了コードwp/codex-052-execution.json、生ログwp/codex-052-*.log、実測wp/codex-052-measurements.json、
完了報告wp/codex-completion-report.md。仕様と実行手順はROADMAP/programs/READMEから参照する。

## Day 52・詳細仕様の監査合格と終了点（2026-12-03）

ユーザーから仕様確定分の監査合格・指摘なしの報告と、コミットして終了する指示を受けた。
監査済み5文書と本終了記録をコミットする。052の実装/テスト/binは未着手。
次回は確定規約に沿うVM部品実装・個別検証から。記事は053の実装/検証/監査後の方針を保持する。
既存day49-demo.txt、disk.img、articles/、wp/の記録はコミット対象に含めない。
開始wp/codex-052-close-start.json、実行ログwp/codex-052-close.log、結果はwp/codex-completion-report.mdを参照する。

## Day 52・D8の採用と詳細規約の確定（2026-12-03）

ユーザーがD8の説明に「OKです」と回答し、D1〜D8が揃った。052を詳細規約へ整理し、索引と現在地を更新した。
部品→統合→再起動/生成物/回帰の検証を規約化。仕様上の未決事項なし。件数/サイズ/実経路/SPは実装後の測定事項。
次は確定規約に沿うVM部品実装・個別検証。052実装/テスト/bin作成は未着手。053や記事作成へは進めていない。
本作業は文書反映のみで実装を開始せず、記事は053の実装/検証/監査後という方針を保持する。
開始wp/codex-052-finalize-start.json、保存前wp/codex-052-finalize-before/、編集/確認wp/codex-052-finalize.py、
確認ログwp/codex-052-finalize.log、差分wp/codex-052-finalize.diff、報告wp/codex-completion-report.md。

## Day 52・D7の採用を反映（2026-12-03）

ユーザーがD7の説明に「OKです」と回答した。最大CALLI3段・12 byte、追加PUSH/POPなし、通常quit/入力EOF時SPの規約を反映した。
D1〜D7は確定、D8は未確定。次はD8の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d7-start.json、保存前wp/codex-052-d7-before/、編集/確認wp/codex-052-d7.py、
確認ログwp/codex-052-d7.log、差分wp/codex-052-d7.diff、報告wp/codex-completion-report.md。

## Day 52・D6の採用を反映（2026-12-03）

ユーザーがD6の説明に「OKです」と回答した。FS作業0x4000〜0x47FFと呼出側の転送/名前/入力/状態の分離を規約へ反映した。
console状態は0x5400〜0x541F。既存の監査修正後の配置を保持し、共通規約に例外を設けない。
D1〜D6は確定、D7・D8は未確定。次はD7の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d6-start.json、保存前wp/codex-052-d6-before/、編集/確認wp/codex-052-d6.py、
確認ログwp/codex-052-d6.log、差分wp/codex-052-d6.diff、報告wp/codex-completion-report.md。

## Day 52・D5の採用を反映（2026-12-03）

ユーザーがD5の説明に「OKです」と回答した。本文最大63 byte＋末尾LF、本文中NUL/CR/LFなし、全体検査後にだけ表示する規約を反映した。
読込失敗のLoad failed.と表示形式不正のInvalid text.を区別し、表示拒否でも媒体を変更しない。
D1〜D5は確定、D6〜D8は未確定。次はD6の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d5-start.json、保存前wp/codex-052-d5-before/、編集/確認wp/codex-052-d5.py、
確認ログwp/codex-052-d5.log、差分wp/codex-052-d5.diff、報告wp/codex-completion-report.md。

## Day 52・D4の採用を反映（2026-12-03）

ユーザーがD4の説明に「OKです」と回答した。公開put/get/removeは成功0・失敗1、FS部品は無出力、consoleは操作別の成否通知とする。
lsの読込失敗/形式不正の区別は051どおり保持する。D1〜D4は確定、D5〜D8は未確定。次はD5の説明と判断。
実装・テスト・生成物作成は未着手。
開始wp/codex-052-d4-start.json、保存前wp/codex-052-d4-before/、編集/確認wp/codex-052-d4.py、
確認ログwp/codex-052-d4.log、差分wp/codex-052-d4.diff、報告wp/codex-completion-report.md。

## Day 52・D3の採用を反映（2026-12-03）

ユーザーがD3の説明に「OKです」と回答した。引数検査→毎回mount/全検査→検索→操作の部品構成・処理順を規約へ反映した。
D1〜D3は確定、D4〜D8は未確定。次はD4の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d3-start.json、保存前wp/codex-052-d3-before/、編集/確認wp/codex-052-d3.py、
確認ログwp/codex-052-d3.log、差分wp/codex-052-d3.diff、報告wp/codex-completion-report.md。

## Day 52・D2の採用を反映（2026-12-03）

ユーザーがD2の説明に「OKです」と回答した。半角空白での厳密な分割、空本文put、本文空白の保持、入力上限を規約へ反映した。
D1・D2は確定、D3〜D8は未確定。次はD3の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d2-start.json、保存前wp/codex-052-d2-before/、編集/確認wp/codex-052-d2.py、
確認ログwp/codex-052-d2.log、差分wp/codex-052-d2.diff、報告wp/codex-completion-report.md。

## Day 52・D1の採用を反映（2026-12-03）

詳細仕様案の監査は合格・指摘なし。ユーザーがD1の説明に「OKです」と回答した。
新fs-consoleを追加し、051の既存部品を同一ABIで複製するD1を仕様へ反映した。旧fs-inspectは保持する。
D2〜D8は未確定。次はD2の説明と判断。実装・テスト・生成物作成は未着手。
開始wp/codex-052-d1-start.json、保存前wp/codex-052-d1-before/、編集/確認wp/codex-052-d1.py、
確認ログwp/codex-052-d1.log、差分wp/codex-052-d1.diff、報告wp/codex-completion-report.md。

## Day 52・詳細仕様案の具体化（2026-12-03）

051の実装監査合格後の再開点に従い、manual/specs/052-fixed-slot-filesystem.mdへD1〜D8の推奨案を追記した。
引数分割・空本文・通知、mountの1/2から公開0/1への対応、作業領域、最大CALLI3段、検証条件を具体化した。
既定の媒体形式・公開ABI・共通13項目を保持。D1〜D8は未確定で、次は本案の監査とユーザー判断を受ける。
052/053の実装・テスト・bin作成は未着手。文書のみのためビルド・回帰は実行していない。
記事は第29回本文まで、L記事は053の実装/検証/監査後の方針を保持し、原稿は編集していない。
開始基準wp/codex-052-detail-start.json、保存前コピーwp/codex-052-detail-before/、
案の追記元wp/codex-052-detail-proposal.md、保存後照合wp/codex-052-detail-verification.log、
差分wp/codex-052-detail.diff、完了報告wp/codex-completion-report.md。

## Day 51・実装監査合格と終了点（2026-12-03）

ユーザーから実装と報告訂正の監査合格・指摘なしと報告された。
ユーザーの指定に従い、監査済み14ファイルと本終了記録をコミットして終了する。
次回はDay 52の詳細仕様の検討から。052/053の実装は未着手で、記事は053の実装/検証/監査後に作成する。
既存day49-demo.txt、disk.img、articles/、wp/の記録はコミット対象に含めない。
開始基準はwp/codex-051-implementation-close-start.json、終了ログはwp/codex-051-implementation-close.log、
コミット結果と終了時状態はwp/codex-completion-report.mdを参照する。

## Day 51・VM部品とfs-inspectの実装・検証（2026-12-03）

確定済み051規約に沿い、VM部品→統合I/O→既存回帰の順で確認した。
部品2,223・I/O77ケース通過。初回I/O75件へ媒体修復/破損後の再読込2件を追加し、77件で再実行した。
最初の組立はheaderの制御byteを.stringへ書けず失敗。ISA/assemblerは変更せず、header検査と構築をMOVI/LDB/STBへ直して成功した。
fs-inspect.binは1,667命令6,668 byte＋17文字列401 byte＝7,069 byte、末尾0x1B9D。
最大CALLI3段・最小SP0xFFFF4、quit時0x100000、EOF時0xFFFFC。再アセンブル一致・別ビルド・通常Makefile入口を確認。
050までの回帰セット、自己テスト、既存cmp、047/049-smoke通過。既存ISA/syscall/サンプル/テストの変更なし。
初期化は隔離した使い捨て媒体のみ。既存disk.imgはhelp/ls/quitの読取確認で保持した。
次は051実装結果の監査。052/053の仕様具体化・実装、記事作成、公開、コミットへは進めていない。
記事本文は第29回まで、L記事は053の実装/検証/監査後という方針を保持する。
開始基準wp/codex-051-start.json、コマンド台帳wp/codex-051-commands.json、生ログwp/codex-051-*.log、
実測wp/codex-051-measurements.json、差分wp/codex-051-implementation.diff、報告wp/codex-completion-report.md。
現在地はROADMAP、操作はprograms/README、検証構成はmanual/test-code-explanations/051-disk-directory.mdを参照する。

## Day 51・詳細仕様の監査合格と終了点（2026-12-02）

ユーザーから詳細仕様・参照修正・具体ABI採用記録の監査合格、指摘なしと報告された。
ユーザーの指定に従い、監査済み6文書と本終了記録をコミットして終了する。051の実装/テストは未着手。
次回は051の確定規約に沿ったVM部品実装と個別検証から。記事は053の実装/検証/監査後に作成する。
既存未追跡day49-demo.txt、記事/wp記録/媒体はコミット対象に含めない。
コミット結果と終了時状態はwp/codex-completion-report.md、開始記録はwp/codex-051-close-start.json、生ログはwp/codex-051-close.logを参照する。

## Day 51・案Bの具体ABIを確認（2026-12-02）

ユーザーが「ではそれで行きましょう」と回答し、fs_mount/fs_listの0成功/1読込I/O失敗/2形式不正と、最初の失敗で復帰する具体設計を採用した。
header不正なら2で復帰しdirectoryを読まない。仕様本文は既にこの内容のため変更なし。052側での受取/公開0/1/通知への対応は未決のまま。
051の実装前確認は完了。次の工程は051のVM部品実装と個別検証。実装・テストは本記録作業では未実施。
開始wp/codex-051-abi-confirm-start.json、編集/検証wp/codex-051-abi-confirm.py、生ログwp/codex-051-abi-confirm.log、差分wp/codex-051-abi-confirm.diff。

## Day 51・確定時の参照記録を修正（2026-12-02）

監査指摘に従い、052の「Day51案/詳細未決」の参照をDay51規約へ訂正した。
fs_mount/fs_listの0/1/2とfs_formatの0/1を明記し、L3での受取・公開0/1や通知への対応は052の未決事項に残した。
051の不要な互換idを削除し、ROADMAP/052のリンクはL2詳細規約の見出しへ更新した。
051の0/1/2と最初の失敗での復帰・header不正時のdirectory未読は、案Bの選択後に具体化した内容としてユーザーへ確認を提示した。
この確認の返答を待ち、実装は開始しない。コード・媒体・記事は変更なし。
開始wp/codex-051-record-fix-start.json、編集/検証wp/codex-051-record-fix.py、生ログwp/codex-051-record-fix.log、差分wp/codex-051-record-fix.diff。

## Day 51・D8採用と詳細規約の確定（2026-12-02）

ユーザーの「現在編んで」は直前に比較した「現在案で」と解釈し、D8の部品検証＋統合検証＋既存回帰を採用した。
D1〜D8が揃ったため051を仕様案から詳細規約へ整理し、索引を更新。件数/サイズ/実CALLI段数は実装後の測定事項として残す。
今回の作業は文書への反映のみ。次の工程は051のVM部品実装・小さい検証から。記事は053の実装/検証/監査後の方針を保持する。
開始wp/codex-051-finalize-start.json、編集/検証wp/codex-051-finalize.py、生ログwp/codex-051-finalize.log、差分wp/codex-051-finalize.diff。

## Day 51・D7の採用を反映（2026-12-02）

ユーザーが2段/3段/4段以上の比較後にD7の最大3段・12 byteを採用した。
051仕様とROADMAPの決定済み/未確定を更新した。残る判断はD8。次はD8の説明。実装は未着手。
開始wp/codex-051-d7-start.json、編集/検証wp/codex-051-d7.py、生ログwp/codex-051-d7.log、差分wp/codex-051-d7.diff。

## Day 51・D6の採用を反映（2026-12-02）

ユーザーがD6を採用。コード/定数は0x0000〜0x3FFF、FS作業は0x4000〜0x47FF、入力/フラグは0x5300〜0x5381へ分離する。
051仕様とROADMAPの決定済み/未確定を更新した。残る判断はD7・D8。次はD7の説明。実装は未着手。
開始wp/codex-051-d6-start.json、編集/検証wp/codex-051-d6.py、生ログwp/codex-051-d6.log、差分wp/codex-051-d6.diff。

## Day 51・D4の採用を反映（2026-12-02）

ユーザーがD4を採用。header無効化→block 1〜15消去→正規headerの17 write、最初の失敗で中止し自動再試行しない。
051仕様とROADMAPの決定済み/未確定を更新した。残る判断はD6〜D8。次はD6の説明。実装は未着手。
開始wp/codex-051-d4-start.json、編集/検証wp/codex-051-d4.py、生ログwp/codex-051-d4.log、差分wp/codex-051-d4.diff。

## Day 51・D3の採用を反映（2026-12-02）

ユーザーがD3を採用。lsの役割は名前・実長の一覧のまま、毎回header→directoryを読み直し、全検査成功後だけ一覧を出す。
051仕様とROADMAPの決定済み/未確定を更新した。残る判断はD4・D6〜D8。次はD4の説明。実装は未着手。
開始wp/codex-051-d3-start.json、編集/検証wp/codex-051-d3.py、生ログwp/codex-051-d3.log、差分wp/codex-051-d3.diff。

## Day 51・D1/D2/D5の採用内容を反映（2026-12-02）

ユーザーが順にD1のhelp追加、D2の比較部品流用/入力部品別名移植、D5の案Bを選択した。
051仕様へ反映し、案Bのfs_mount/fs_listを0成功/1読込I/O失敗/2形式不正へ具体化した。
validator/fs_formatと052/053の公開FS部品の0/1契約は保持する。
D3・D4・D6〜D8は未判断。次はD3から順に説明して判断を受ける。実装へは進めていない。
開始wp/codex-051-decisions-start.json、編集/検証wp/codex-051-decisions.py、
生ログwp/codex-051-decisions.log、差分wp/codex-051-decisions.diff、報告wp/codex-completion-report.md。

## Day 51・詳細仕様案の具体化（2026-12-02）

再開点に従いmanual/specs/051-disk-directory.mdへD1〜D8の推奨案を追記した。
fs_mount/fs_format/fs_listとvalidatorの契約、固定scratch、最大CALLI3段/12 byte、
入力127 byte、mkfs YES完全一致、通知全文、名前と十進実長の一覧、故障注入条件を提案した。
既定の媒体形式・共通13項目を保持。詳細は未確定のままで、次は本詳細案の監査とユーザー判断を受ける。
051のコード/テスト/binは作成せず、既存disk.img・記事へ変更なし。文書のみのためビルド・回帰は実行していない。
開始基準wp/codex-051-detail-start.json、編集wp/codex-051-detail-edit.py、
保存後検証wp/codex-051-detail-verification.log、差分wp/codex-051-detail.diff、報告wp/codex-completion-report.md。
現在地はROADMAP、記事の配分と全実装後の執筆方針はarticles/ROADMAP.mdを参照する。

## 作業終了時の再開点（2026-12-02）

ユーザーから050実装の指摘修正監査は合格・指摘なしと報告された。
最終件数はhost102/VM100/作成部品6/guest38/I/O73。仕様・解説・実行手順・索引・現在地はこの到達点と一致する。
ユーザーの利用枠節約の指定により、ここでコミットして終了する。051は仕様カードの読取りだけで、詳細案の追記や実装はしていない。
次回は051の詳細未決事項の仕様案化から再開する。050→053の順次実装・段階監査と、記事は全実装後の方針を保持。
記事・wp記録・disk.imgはGit管理外のまま保持し、既存の未追跡day49-demo.txtをコミット対象にしない。
本コミットの結果と終了時の状態はwp/codex-completion-report.mdを参照する。

## Day 50・実装監査の指摘3件を修正（2026-12-02）

host/VMの検証に00〜FF反復のread/write2件を追加し、host102/VM100/作成部品6が通過。
既存ケース・期待値を保持。前の実装記録の100/98は追加前の実行値として残す。
トップREADMEのDay50アンカーを追加し、ROADMAPの保持対象へ14/15を加え、L仕様案の表現を修正。
仕様/解説/操作手順/現在地の必要箇所を最新件数へ更新。製品コード/asm/bin/媒体は保持。
採用指示の会話転記はwp/codex-050-adoption-context.md。再承認を求めず既存承認を参照する。
開始基準wp/codex-050-implementation-audit-start.json、テストwp/codex-050-implementation-audit-tests.log、
差分wp/codex-050-implementation-audit.diff、照合wp/codex-050-implementation-audit-verification.log、報告wp/codex-completion-report.md。
次は指摘修正の監査を受ける。051以降の実装や記事作成には進めていない。

## Day 50・ブロック入出力の実装・検証（2026-12-02）

ユーザーが共通13項目・D1〜D9・Day50〜53を採用し実装を指示した。050を確定して部品→VM→guest→サンプルの順で実装した。
host100/VM98/作成部品6/guest38/I/O・作成CLI73件と既存回帰/自己テスト/cmp/047・049-smokeが通過。
最初のhostテストはmacOSのmkdtemp宣言条件不足でコンパイル失敗。テスト側を修正し成功、失敗ログも保持。
全0/FFのread/write4件を追加。初回ログはhost小配列/作成部品も含む混合集計102件、追加後106件だった。
最終集計でhost100/VM入口98/作成部品6へ区別し、VM実行としての二重計上を除いた。ケース削除・期待値緩和はしていない。
block-demo.binは150命令600 byte＋14文字列300 byte＝900 byte、末尾0x384<=0x4000。再アセンブル全byte一致。
直接/monitor再起動、独立ビルドVM/assembler/作成ツール、Makefileの通常入口を確認した。
読者と同じリポジトリ直下でdisk.imgを新規作成→write/quit→別起動read/quitを実行し、全stdoutと媒体全byteを確認。
媒体8192 byteは作業ディレクトリに保持。既存disk.imgが無いことを検査してから作成し、別の保存ファイルへ触れていない。
.gitignoreへ生成媒体とツール実行ファイルを追加。既存047/049-smokeは新依存headerコピーだけ追加し、期待値を保持。
現在地はROADMAP、操作はprograms/README、仕様/解説は050の各カードを参照する。
開始基準wp/codex-050-start.json、実行台帳wp/codex-050-commands.json、生ログwp/codex-050-*.log、
guest先行部品wp/codex-050-parts-tested.asm、ローカル実演wp/codex-050-local-demo-evidence.json、報告wp/codex-completion-report.md。
次は050実装の監査を受ける。051以降の実装へ自動で進まず、記事は053の実装/検証/監査まで揃った後に作成する。

## 段階L・順次実装と050詳細仕様案（2026-12-02）

ユーザーは050→051→052→053の順次実装、各段階の監査、記事作成は全実装が揃った後と指定した。
読者の確認はローカル作業ディレクトリ内で完結し、一時ファイルを保存して手動解析する手順は使わない。
050の未決詳細をD1〜D9の案へ具体化した。disk.imgへのwrite→VM再起動→readで512 byte全体照合を画面確認する案。
入力127 byte、通知全文、配置/leaf規約、host部品型/I/O境界、検証内容も仕様案へ追記した。
共通13項目とD1〜D9の技術上の選択・仮Day番号は判断前の案として保持。新たな未決詳細を確定して実装へ進めていない。
次は050詳細案の監査/判断を受け、確定後に050の部品確認から始める。051以降は前段の実装監査合格後に進む。
記事の構成案/本文は053の実装・検証・監査まで揃った後。過去の各段階ごとの記事作成という記録より本指定を優先する。
開始基準wp/codex-050-detail-start.json、編集wp/codex-050-detail-spec.py、
文書検証wp/codex-050-detail-verification.log、差分wp/codex-050-detail.diff、報告wp/codex-completion-report.md。

## 段階L・仕様案をDay番号付きカードへ分割（2026-12-02）

ユーザーの指摘で、Day 49に続く050-block-storage.md、051-disk-directory.md、
052-fixed-slot-filesystem.md、053-disk-multiline-editor.mdへ既存L案を分割した。
正本はmanual/specs/の番号付きカード。全体設計・13項目の推奨案は050、段階固有の規約は各カードに置く。
番号・仕様の未決状態は保持し、実装を開始していない。現在の参照先はROADMAPとmanual索引から辿れる。
旧manual/specs/L-virtual-disk-filesystem.mdはwp/codex-l-numbered-original.mdへ移動して保存した。
以下の過去記録に残る旧ファイル名は当時の所在である。
開始基準wp/codex-l-numbered-start.json、移行スクリプトwp/codex-l-numbered-specs.py、
差分wp/codex-l-numbered.diff、検証wp/codex-l-numbered-verification.log、報告wp/codex-completion-report.md。

## 段階L・工程と記事の境界を仕様案へ追記（2026-12-02）

ユーザーの依頼でmanual/specs/L-virtual-disk-filesystem.mdの「各段階と記事の境界」を追加した。
L1/第30回はブロック復元、L2/第31回は形式と一覧、L3/第32回で最小FS、L4/第33回でeditorによる行列復元と明記。
既存の表と成功条件を具体化した追記で、13項目と番号は未確定のまま。実装や記事本文の作成へは進んでいない。
開始基準wp/codex-l-spec-scope-start.json、差分wp/codex-l-spec-scope.diff、検証wp/codex-l-spec-scope-verification.log、報告wp/codex-completion-report.md。

## 段階L・仮想ディスクと自作FSの仕様案／記事配分案（2026-12-02）

ユーザーの依頼でmanual/specs/L-virtual-disk-filesystem.mdを作成した。
L1ブロック転送、L2形式/一覧、L3ファイル操作、L4新editor接続の4段階を推奨。
512 byte×16 block、8ファイル×最大512 byteの固定配置、14/15のblock read/write、
明示format、VM側での名前/長さ管理、I/O失敗時保証と限界を記載した。
13項目・Day 50〜53・第30〜33回は推奨案で未確定。段階別カードで部品ABI/通知/配置の詳細を確定してから実装する。
次は本案への判断と監査結果を受けること。案を確定して実装・記事本文へ進めていない。
記事の配分と各回の到達点はarticles/ROADMAP.mdのL記事配分節、実装の現在地はROADMAP.mdを参照する。
開始基準wp/codex-l-spec-start.json、保存前後比較wp/codex-l-spec-changes.json、
検証スクリプトwp/codex-l-spec-verify.py、生ログwp/codex-l-spec-verification.log、報告wp/codex-completion-report.md。
文書のみでビルド・コードテスト・bin/媒体生成は行っていない。旧記事本文・構成案・既存コード/テスト/binは保持。

## 第29回・操作例を専用ファイル名へ変更（2026-12-02）

本文と構成案の操作例をリポジトリ直下での実行へ変更した。
保存はday49-demo.txt、不正形式はday49-bad.txt、欠落確認はday49-missing.txtを明示する。
作業場所を移動せず、editor/monitor終了後に元のシェルへ戻る手順とし、以前のmemo.txt/lines.txtを操作しない。
直接起動・monitor再起動・不正/欠落loadの3例を実行し、stdout全文・保存byte列を確認した。memo.txtは内容を保持し、lines.txtは実行前後とも存在しないことを確認した。
検証で新規作成したday49-demo.txt/day49-bad.txtだけを後片付けし、製品コード・bin・テストは保持。
開始基準wp/codex-article29-dedicated-start.json、実行wp/codex-article29-dedicated-demo.log、
照合wp/codex-article29-dedicated-evidence.json、文書確認wp/codex-article29-dedicated-verification.log、報告wp/codex-completion-report.md。
原稿所在・本文作成済みの状態はarticles/ROADMAP.mdを参照。初稿や改稿の既存証拠は当時の記録として保持する。

## 第29回・複数行の保存・復元のブログ本文作成（2026-12-02）

ユーザー報告で構成案の監査は合格・指摘なし。その構成案に沿ってarticles/unix-cafe-handmade-vm-29.txtを作成した。
WordPressのコードエディタ用ブロック形式で、10節・実ソース5抜粋・操作3例を収録。
一時ディレクトリへの直接起動、monitor経由の起動し直し、不正/欠落loadを実行し、stdout全文・保存byte列・失敗後保持を確認した。
前回の第28回本文は文体・ブロック形式の参照のみで保持。構成案末尾の公開設定/画像プロンプトも保持した。
2026-12-02時点でWordPress実画面確認・画像生成・公開・コミット・pushは未実施。
記事進行はarticles/ROADMAP.md、実装の現在地はROADMAP.mdを参照する。Lの仕様作成には進んでいない。
開始基準wp/codex-article29-start.json、照合wp/codex-article29-evidence.json、
操作生ログwp/codex-article29-demo.log、文書照合wp/codex-article29-verification.log、差分wp/codex-article29.diff、報告wp/codex-completion-report.md。
makeでVM/binを確認（up to date）。製品コード・テスト・生成物は保持し、回帰セット・自己テスト・bin再生成は行っていない。
以下は各作業時点の記録として保持する。

## 第29回・複数行の保存・復元の構成案作成（2026-12-02）

articles/2026-12-02-vm-multiline-storage-049-outline.mdを作成した。
第28回のメモリ内編集に続き、K2/Day 49のLF形式・名前付きbyte転送・全検査後の本文反映を10節で扱う。
前回同様に公開設定とアイキャッチ用プロンプトを末尾へ保存した。
2026-12-02時点で第29回本文・画像生成・公開・コミットは未実施。記事作業の続きは構成案に沿った本文作成。
実装の次の候補Lとは区別し、記事進行はarticles/ROADMAP.md、実装の現在地はROADMAP.mdを参照する。
開始基準wp/codex-article29-outline-start.json、照合wp/codex-article29-outline-evidence.json、
生ログwp/codex-article29-outline-verification.log、差分wp/codex-article29-outline.diff、報告wp/codex-completion-report.md。
文書のみのため、コードテスト・ビルド・bin再生成は行っていない。以下は各作業時点の記録として保持する。

## 第28回・複数行編集のブログ本文作成（2026-12-02）

articles/unix-cafe-handmade-vm-28.txtにWordPressコードエディタ用の本文を保存した。
構成案の10節に沿って、操作例、行数と固定長スロット、検査後のコピー、挿入・削除の方向を説明。
前回と同じloos-hcb/code-blockを使い、タイトルは貼り付け時に非ブロック文字列を残さないh1ブロックにした。
コード6抜粋・画面例2つを静的照合。構成案末尾の公開設定・アイキャッチ用プロンプトは保持した。
本文は作成済みで、WordPress実画面の表示確認・画像生成・公開・コミット・pushは未実施。
記事進行と原稿はarticles/ROADMAP.md、実装の現在地はROADMAP.mdを参照する。
開始基準wp/codex-article28-start.json、照合wp/codex-article28-evidence.json、
生ログwp/codex-article28-verification.log、報告wp/codex-completion-report.md。
コードテスト・ビルド・bin再生成は文書のみのため行っていない。以下は各作業時点の記録として保持する。

## 第28回・複数行編集の構成案作成（2026-12-02）

articles/2026-12-02-vm-multiline-editor-048-outline.mdを作成した。前回の第27回構成案を参照し、Day 48のメモリ内編集を第28回の主題にする。
行数と固定長スロット、挿入/削除のコピー方向、不正入力時の本文保持を中心に、10節の構成と末尾の公開設定/アイキャッチ用プロンプトを保存。
K2/Day 49の保存・復元は後続回へ分け、本文・画像生成・公開・コミットは行っていない。
次の記事作業は構成案に沿った本文作成。実装の現在地はROADMAP、記事進行はarticles/ROADMAP.mdを参照する。
開始基準wp/codex-article28-outline-start.json、照合wp/codex-article28-outline-evidence.json、
生ログwp/codex-article28-outline-verification.log、報告wp/codex-completion-report.md。
文書のみでコードテスト・ビルド・bin再生成は行っていない。

## 読者向け文書と内部の作業記録の書き分け修正（2026-12-02）

ユーザーの指摘で、2026-12-01の743f9e3がDay 41〜47から承認経緯・作業指示を除いた整理だったことを確認した。
Day 48/49で再混入した同種の文言を仕様・解説・ROADMAPから除き、機能と技術上の規約を説明する形へ戻した。
manual/DOC_UPDATE_CHECKLIST.mdとwp/指示書/codex指示書.mdへ書き分けと保存後確認の恒常ルールを明記した。
内部の承認/監査/公開・コミット判断は本記録・WORKLOG・wpへ保持する。既存の作業履歴は変更していない。
開始基準wp/codex-reader-docs-start.json、差分wp/codex-reader-docs.diff、照合wp/codex-reader-docs-evidence.json、
生ログwp/codex-reader-docs-verification.log、報告wp/codex-completion-report.md。
文書のみでコードテスト・ビルド・bin再生成は行わない。コミット・pushは行っていない。

## Day 49・複数行の保存・復元K2の実装・検証完了（2026-12-02）

ユーザーが仕様案監査合格後に推奨12項目とDay 49を承認し、実装を指示した。
[仕様](specs/049-multiline-storage.md)を確定して部品→VM統合→変換部品→新サンプルの順に確認。
host136・VM136・変換569・I/O377件と既存回帰・自己テスト・cmp・047-smokeが通過。
別ビルドVM/assembler・通常入口・monitor復帰/再起動も確認した。
現在地は[ROADMAP](../ROADMAP.md#current-status)、検証は[解説](test-code-explanations/049-multiline-storage.md)、
実行手順は[programs/README](../programs/README.md#day-49-複数行の保存と復元)を参照する。
開始基準wp/codex-049-start.json、承認仕様控えwp/codex-049-approved-spec-before-code.md、変換規約控えwp/codex-049-codec-spec-before-code.md、
コマンドwp/codex-049-evidence.json、生ログwp/codex-049-log-01.txt以降、報告wp/codex-completion-report.md。
部品03/VM04/変換06/生成07/新対象08/別ビルド09/回帰10/自己テスト11/cmp12/047-smoke13。
047-smokeは一時環境への新依存ヘッダコピー1項目だけを追加し、期待値を保持した。
次はK2の監査結果またはユーザー指定を受けること。Lの仕様作成・記事・公開・コミットは自動で進めない。
以下の記録は各作業当時の状態を保持する。

## 段階K2・複数行の保存・復元の仕様案作成（2026-12-02）

ユーザーの明示依頼で[Day 49仮番号の仕様案](specs/049-multiline-storage.md)を作成した。
12項目とDay番号はユーザー判断待ち。次は案への判断を受け、承認前に実装しない。
K1は最終監査合格・8d0c7c0へコミット済み。現在地/案の要点は[ROADMAP](../ROADMAP.md#current-status)を参照する。
仕様案を再作成せず、記事作成・公開・次段階へ自動で進まない。
開始基準wp/codex-k2-spec-start.json、照合wp/codex-k2-spec-evidence.json、
生ログwp/codex-k2-spec-verification.log、報告wp/codex-completion-report.md。
文書のみでコードテスト・ビルド・bin再生成は行っていない。以下の記録は各作業当時の状態を保持する。

## Day 48・メモリ内の複数行編集K1の実装・検証完了（2026-12-02）

ユーザーがK1の推奨10項目とDay 48の番号を承認し、実装の継続を指示した。
[仕様](specs/048-multiline-editor.md)を確定し、部品226件を確認してから新multiline-editorへ統合した。
入出力282件と既存Day 47回帰セット・自己テスト・cmp・047-smokeが通過。
別ビルドVM/assembler、Makefile起動入口、monitor復帰・再起動も確認した。
生成物と行操作の検証内容は[解説](test-code-explanations/048-multiline-editor.md)、
現在地と次の候補は[ROADMAP](../ROADMAP.md#current-status)を参照する。
初回計測はEOF時SPの誤った期待で失敗し、既存停止規約に合わせて修正・再実行した。製品asm/binとケース定義は保持。
開始基準wp/codex-048-start.json（直前の仕様案/文書変更を含む）、
コマンド/終了コードwp/codex-048-evidence.json、生ログwp/codex-048-log-01.txt以降、
報告wp/codex-completion-report.md。部品先行03、対象最終06、別ビルド07、回帰08、自己テスト09、cmp10、047-smoke11。
次は監査結果またはユーザー指定を受けること。K2の仕様作成・実装、記事作成・公開・コミットは自動で進めない。

## 段階K・複数行編集の仕様案作成（2026-12-02）

ユーザーの明示依頼で[Day 48仮番号の仕様案](specs/048-multiline-editor.md)を作成した。
K1のメモリ内編集とK2の保存拡張を分け、K1の10項目と仮番号はユーザー判断待ち。
次は仕様案への判断を受けて反映すること。案の再作成や、承認前の実装を行わない。
現在地と分割方針は[ROADMAP](../ROADMAP.md#current-status)を参照する。
開始基準wp/codex-k-spec-start.json、照合生ログwp/codex-k-spec-verification.log、
証拠wp/codex-k-spec-evidence.json、報告wp/codex-completion-report.md。
文書のみでコードテスト・ビルド・bin再生成は実施していない。

## 第27回と周辺記録の整理（2026-12-01）

第27回の構成案・本文を作成済み。初稿後にユーザーが地の文を改稿し、指摘したロード順/標準入力EOFの説明2か所を修正済み。13個のコードブロックは保持している。
現在の本文照合はwp/codex-article27-review-result.jsonとwp/codex-article27-review-fix-evidence.json。初稿の7932字/タイトル追加後7979字は当時の測定で、改稿後の現在値として扱わない。
第26回の結びは明示依頼で第27回への内部リンク付きに更新した。公開設定と画像プロンプトは第27回構成案に記録済みで、本文にはユーザー追加の画像参照がある。公開状態は確認していない。
Jの実装は最終監査合格・818202fへコミットしpush済み。K〜Nは未着手、残り8〜12記事の概算は技術/記事ROADMAPへ記録した。
次は記事確認結果またはユーザー指定を受けること。Kの仕様案作成・公開・コミットへは自動で進まない。
文書のみを整理し、コードテスト・ビルド・bin再生成は行っていない。整理記録はwp/codex-peripheral-docs-evidence.json、確認一覧はwp/codex-completion-report.md。
以下の完了記録は各作業時点の履歴を保持する。

## 第27回本文作成完了（2026-12-01）

ユーザー報告でDay 47の最終監査は合格・指摘なし。その後、実装を818202fへコミットしGitHubへpush済み。
明示依頼により第27回構成案に沿ったWordPressブロック形式の本文をarticles/unix-cafe-handmade-vm-27.txtへ作成した。
本文は空白を除く可視文字7932字、見出し10節、実ソース抜粋7か所・画面例2件を照合した。画像・公開・記事のコミットは未実施。
コードテスト・ビルド・bin再生成は行わず、監査済み既存ログと実ソース/固定期待値を参照した。第26回本文と製品実装を保持した。
開始基準wp/codex-article27-start.json、照合wp/codex-article27-evidence.json、生ログwp/codex-article27-verification.log、報告wp/codex-completion-report.md。
記事本文の監査結果確認が次。次機能の仕様作成・実装はユーザー指定に従う。以下は本文作成前の記録。

## Day 47・shellからeditorへの名前転送の実装・検証完了（2026-12-01）

ユーザーがDay 47の仕様案の推奨12項目を承認し、部品→VM統合→新サンプル生成・入出力検証まで完了した。
新argument-shellのedit [name]はSYSCALL 11で固定argument-editor.binを起動する。
親R0の32 byte名前領域を検証し、子0xB00へコピー、子R0=0xB00で開始する。新入口のロード上限は0xB00。
起動名を名前なしsave/loadの既定名とし、空名/直接起動はline.txt。明示別名はその操作だけで、既定名を変えない。
本文は空から始まり、自動load/saveは行わない。明示loadで欠落なら失敗通知を出して編集を続ける。
旧shell/editor/named-editorと6/8・未実装7・4/5/9/10の規約を保持した。

部品はロード16・名前88ケースを先に確認。統合後も同じ部品とVM経由37ケースが通過した。
新I/O445ケースはeditor直接157、shell経由156、起動名52、shell52、起動/復帰28。
新shellは254命令1016 byte＋14文字列287 byte＝1303 byte、新editorは310命令1240 byte＋18文字列408 byte＝1648 byte。
末尾の次は0x517/0x670<=0x800。再アセンブル一致・保存本文一致・旧ソース/テスト/binの開始時ハッシュ保持を確認。
[仕様](specs/047-editor-name-transfer.md)と[解説](test-code-explanations/047-editor-name-transfer.md)を参照する。

確認済み（最終状態ですべて終了コード0）:

```sh
make test-editor-name-transfer-parts test-editor-name-transfer
make test-named-line-storage-parts test-named-line-storage test-shell-editor-parts all test-shell-editor test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage test-line-copy test-line-editor test-command-split test-command-arguments test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
python3 wp/codex-047-smoke.py
```

別ビルドVM、Makefile通常入口、monitor復帰も確認した。
最初のbuild2件、新I/Oのケース名重複とfetch失敗入力、別ビルド確認の依存ファイル不足の失敗ログを保持し、修正して再実行した。
開始基準wp/codex-047-start.json、実行記録wp/codex-047-evidence.json、生ログwp/codex-047-log-01.txt以降、報告wp/codex-completion-report.md。
次は監査結果の確認。記事作成・公開・コミット・K以降の仕様作成/実装はユーザー指定に従う。
WORKLOGのDay 46の過去記述は保持した。以下の仕様案記録は承認前の状態を示す。

## 段階J・shellからeditorへの名前転送の仕様案作成（2026-12-01）

再開指示に従い[Day 47の仕様案](specs/047-editor-name-transfer.md)を作成した。具体仕様は未承認。
推奨は旧サンプルを保持した新argument-shell/editor、固定子を起動するSYSCALL 11、親R0の名前を子0xB00へコピーし子R0で示す案。
名前付きeditの起動名を名前なしsave/loadの既定名とし、自動loadせず本文は空で開始する。
名前なしeditはline.txt、明示別名はその操作だけ。欠落時は明示loadが失敗して編集を続ける。
番号・名前文法・配置・初期状態・ロード上限等を含む12項目はユーザー判断待ち。承認前に実装しない。
文書のみでコードテスト・ビルド・bin再生成は行っていない。記事・公開・コミットも未実施。
開始基準wp/codex-j-spec-start.json、照合生ログwp/codex-j-spec-verification.log、証拠wp/codex-j-spec-evidence.json、報告wp/codex-completion-report.md。
WORKLOGのDay 46過去記述の判断待ちは継続し、その本文を変更していない。
以下はDay 47の仕様案作成前の記録であり、「次」は各記録時点の状態を示す。

## Day 46コミット・第26回の原稿作成完了（2026-11-24）

ユーザー報告で最終再監査は合格。明示指示により実装と監査修正を0a29aa8（Add Day 46 named line save and load）へコミットした。
記事はその後に作成。構成案はarticles/2026-11-24-vm-named-line-storage-046-outline.md、本文はarticles/unix-cafe-handmade-vm-26.txt。WordPress形式・git管理外の未公開下書き。
本文は空白を除く可視文字7995字、見出し10節。実ソース7か所、画面例2件、SYSCALL 9/10の位置・binの296命令/1550 byte、最終テスト記録とブロック対応を照合した。
記事作成時にコードテスト・ビルド・bin再生成は行わず、最終監査で確認された記録を参照した。公開・push・次機能の実装は行っていない。
WORKLOGのDay 46の過去記述についてはユーザー判断待ち。ファイル内容はコミット前から変更していない。記事記録はここへ置く。
記事ROADMAPと技術ROADMAPを第26回作成済みへ更新。実装コミット後のこれら記事進行用の文書更新は未コミット。
開始基準wp/codex-day46-article-start.json、実装コミットの記録wp/codex-day46-article-command-log.json、照合wp/codex-day46-article-evidence.json、報告wp/codex-completion-report.md。
以下は記事作成前の完了記録であり、その中の未作成・次という記述は各記録時点の状態を示す。

## Day 46名前付き保存の実装・検証完了（2026-11-24）

仕様046の推奨案一式は2026-11-24にMuse経由で承認済みであると、ユーザーが本伝達で確認した。仕様を確定し、部品152ケースを確認してからVMのSYSCALL 9/10へ統合した。
VM経由の同じ152ケースと、新named-editorの入出力157ケースが通過。名前1〜31 byte、名前なしline.txt、本文0〜63 byte、失敗時保持、直接上書きを実装。
新named-editorは直接またはmonitorから起動し、旧shellのeditと旧editorは保持する。親子への引数転送は追加していない。
監査修正後は296命令1184 byte＋16文字列366 byte＝1550 byte、末尾の次0x60E<=0x800。入力0x800、名前0x840、編集0x900、状態0xA00/0xA01。
再アセンブル一致・保存本文一致、旧ソース/テスト/サンプル89ファイルの開始時SHA-256保持を確認。第25回本文も保持。
既存のDay 45回帰セット全体、自己テスト、既存cmpは実装時の確認記録。別ビルドVMとMakefile通常入口は、条件付き合格後の最終状態で2026-11-24に再実行して通過した（wp/codex-day46-conditional-log-04.txt / 05.txt）。
最初のビルドのhelp文字列長を修正し、失敗ログも保存。最初のI/O失敗を入力ベクトルの誤りとした前の扱いは撤回し、元仕様に合わせて60空白＋save aをファイル操作失敗として実装・テストを修正した。詳細は[仕様](specs/046-named-line-storage.md)と[解説](test-code-explanations/046-named-line-storage.md)。

対象テストは条件付き合格後の最終状態で再実行し、部品152・VM152・I/O157件が通過した（すべて終了コード0）。独立ケースは59空白・65 byte、ループのケースは60空白・66 byteで、157件の重複なしも確認。
対象テスト生ログはwp/codex-day46-conditional-log-03.txt、重複照合は02.txt。開始/終了時刻・実行前後のasm/binハッシュはwp/codex-day46-conditional-evidence.json。
以下の対象テスト以外の回帰セット・自己テスト・既存cmpは監査修正前の実装時の結果であり、監査修正後に再実行したものではない。
確認コマンド:

```sh
make test-named-line-storage-parts test-named-line-storage
make test-shell-editor-parts all test-shell-editor test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage test-line-copy test-line-editor test-command-split test-command-arguments test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

開始基準wp/codex-day46-start.json、コマンド・終了コード・全文wp/codex-day46-evidence.json、生ログwp/codex-day46-log-01.txt以降、報告wp/codex-completion-report.md。
次は監査結果の確認。第26回原稿・公開・コミット、Jの仕様作成と実装は未実施。以下の仕様案記録は承認前の状態である。

## 進行方針承認・Day 46名前付き保存の仕様案（2026-11-24）

ユーザーがI〜Nの進行方針を承認し、その方向で進めるよう指示した。ROADMAPとarticles/ROADMAP.mdに反映し、[仕様案046](specs/046-named-line-storage.md)を作成した。進行方針と個別仕様の承認は区別する。
推奨は別サンプルnamed-editorの直接起動、save/loadの名前1つ、1〜31 byteの制限付きASCII名、名前なしは従来のline.txt。旧shell/editorとSYSCALL 4/5/6/8は維持する。
新SYSCALL 9/10、R0=本文/R1=名前、入力0x800・名前0x840・編集0x900・入力状態0xA00/0xA01、直接上書き等を推奨案として記載。これら11項目は案作成時点では未承認だったが、2026-11-24にMuse経由で承認済みであることをユーザーが確認した。
既存の引数拒否を変えず、Jのshellから子への名前転送とK以降は後段へ回す。
仕様案作成後に承認済みとなり、部品確認→VM統合→新サンプル生成・検証まで実施した。仕様046は現在、承認済み。
2026-11-24の作業は文書のみ。コードテスト・ビルド・bin再生成・第26回原稿は実施していない。
開始基準はwp/codex-day46-spec-start.json（前のROADMAP整理の未コミット変更を含む）、確認ログはwp/codex-day46-spec-verification.log、証拠はwp/codex-day46-spec-evidence.json、報告はwp/codex-completion-report.md。
以下のROADMAP整理記録は進行方針承認前の状態であり、案作成を繰り返す指示ではない。

## 第25回と実装を照合したROADMAP整理（2026-11-24）

ユーザーの依頼で第25回本文と現行ソースを照合し、[技術ROADMAP](../ROADMAP.md)とarticles/ROADMAP.mdに未承認の進行案を記録した。
第25回の固定editor起動・親子の独立メモリ・固定line.txtの説明は現行ソースと合っている。結びは次の機能を確約していない。本文は変更していない。

推奨順は、I: editor内で名前付きsave/load → J: shellから子へ名前を渡す → K: 複数行 → L: 仮想ディスク・自作FS → M: VM上のOSサービス・起動復帰 → N: キー入力・画面編集。
これは記事番号やDay番号の割当て、仕様承認ではない。L・Mの詳細な順序はhostとVMの責務を設計する際に見直す。

次回はIだけの仕様案を作る。制限付きの名前を1つ渡す案とし、名前の文法・長さ・置き場所、名前なしsave/loadの扱い、VMからの名前と本文の渡し方、失敗時の保持を推奨案と比較案で整理する。
本文0〜63 byte、既存line.txtとSYSCALL 4/5/6/8の約束を維持する方針。新しいsyscall番号・レジスタ・配置・上限は未決で、承認前に確定しない。
shellのedit引数、子への引数転送、自動load、複数行、画面制御はIに含めない。仕様カード045の後回し事項はDay 45の範囲として保持する。
2026-11-24の作業はロードマップ整理まで。新仕様カード・実装・第26回原稿は作成せず、コードテスト・ビルド・bin再生成は実施していない。
開始状態はwp/codex-roadmap-20261124-start.json、確認記録はwp/codex-roadmap-20261124-evidence.json、報告はwp/codex-completion-report.md。
以下は過去の完了記録であり、その中の「次」「未実施」は各日付時点の状態を表す。

## Day 45・第25回の原稿作成完了（2026-11-20）

ユーザーの明示依頼により、第25回の構成案とWordPress形式の本文を作成しました。git管理外の未公開下書きです。
本文は空白を除く可視文字7948字、見出し10節。実ソース7か所、2つの画面例、binの命令位置・サイズ、既存の検証記録、WordPressブロック対応を照合しました。
コード・テスト・生成物・過去原稿は変更せず、コードテストとbin再生成も行っていません。
記事ロードマップとWORKLOGを更新。確認結果はwp/codex-day45-article-evidence.json、開始状態はwp/codex-day45-article-start.jsonです。
第25回の公開・コミットは行っていません。以下は記事作成前の実装記録です。

## Day 45 shell / editor分離の実装・検証完了（2026-11-20）

ユーザーが推奨案を承認し、継続指示により[仕様](specs/045-shell-editor.md)を確定して実装しました。
`make run-shell`からeditで固定editor.binを独立した子VMとして同期起動します。入口はSYSCALL 8で、既存6と未実装7は維持。
editorは毎回空、固定line.txtへのsave/loadは明示操作。quitでshellへ戻り、未保存内容は破棄します。
ロード部品14ケースを確認後に統合し、ロード14・VM経由20・入出力265ケースが通過しました。
shellは139命令556 byte + 14文字列271 byte = 827 byte、editorは157命令628 byte + 15文字列337 byte = 965 byte。
再アセンブル一致、本文byte一致、旧サンプルの保持、Day 44回帰セット、自己テスト、既存cmpを確認済みです。
別ビルドVMとmonitor復帰、Makefileの通常入口も確認しました。[解説](test-code-explanations/045-shell-editor.md)を参照。

確認済み（すべて終了コード0。部品確認後に統合し、以下を実行）:

```sh
make test-shell-editor-parts all
make test-shell-editor
make test-program-launch-parts test-program-launch test-line-storage-parts test-line-storage test-line-copy test-line-editor test-command-split test-command-arguments test-small-asm test-small-asm-labels test-small-asm-strings run-asm-string all test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

生ログはwp/codex-day45-evidence.json、開始状態はwp/codex-day45-start.json、報告はwp/codex-completion-report.md。
次は監査結果の確認。記事作成・公開・コミットは未実施。以下は仕様承認・案作成時の記録です。

## Day 45の仕様承認・実装着手（2026-11-20）

ユーザーが会話で推奨案を承認し、継続を指示しました。[仕様カード](specs/045-shell-editor.md)を確定し、部品確認から実装します。
以下の仕様案作成記録は承認前の状態です。

## Day 45 shell / editor分離の仕様案作成（2026-11-20）

[仕様案](specs/045-shell-editor.md)を作成しました。新shellのeditから固定のeditor.binを独立した子VMで同期起動し、
編集・保存・読み込みをeditorへ分ける案です。既存SYSCALL 6と未実装7の負のテストを維持するため、新入口は8を推奨しています。
editor起動時は空、保存先は既存line.txt、保存・読み込みは明示操作、終了後はshellへ戻ります。
責務、名前・プロンプト、起動入口と番号、編集内容の寿命、終了通知はすべて未承認です。
次はユーザー判断をカードへ反映すること。仕様案作成は完了しているため繰り返さず、承認前に実装へ進みません。
今回は仕様案と記録のみ。コード・テスト・生成物・記事は変更せず、コードテストも再実行していません。

## Day 44・第24回の原稿作成完了（2026-11-11）

ユーザー報告で実装とテスト補強の再監査は合格・指摘無し。明示依頼により構成案とWordPress形式の本文を作成しました。
第24回はgit管理外の未公開下書き。本文は空白を除く可視文字7570字、見出し10節です。
実ソース7か所、命令位置とサイズ、監査済みstdoutと画面例、追加assertの負の確認5件の記録、WordPressブロック対応を照合しました。
コードテストの再実行と生成物の再生成は行っていません。以下は原稿作成前の実装記録です。

## Day 44の実装・検証完了（2026-11-11）

ロード部品13ケースを確認してからVMへ統合し、同じロード13ケースとVM経由17ケースが通過しました。
新規入出力28ケースと、Day 43から継承した142ケースの合計170ケースを確認しました。
親は191命令764 byte + 20文字列434 byte = 1198 byte（末尾の次0x4AE）。子は3命令12 byteです。
親の状態保持、子の1000回の初期化、共有入力・line.txt、失敗後の継続、monitor復帰、再アセンブル一致を確認しました。

確認済み（すべて終了コード0）

```sh
make test-program-launch-parts
make test-program-launch
make test-line-storage-parts
make test-line-storage
make test-line-copy test-line-editor test-command-split test-command-arguments
make test-small-asm test-small-asm-labels test-small-asm-strings
make run-asm-string all test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

既存の件数・旧サンプルのbyteを維持。共通の保存テストには新しい親を検査する任意の--launcherを追加しました。
別ビルドVMとMakefileの通常の起動入口も確認しました。以下はDay 43以前の記録です。

## Day 43・第23回の原稿作成完了（2026-11-06）

ユーザー報告で実装監査は合格。ログ[19]の指摘は監査側の読み取り誤りとして取り下げられ、報告とJSONは最初から一致していました。
ユーザーの明示依頼で第23回の構成案とWordPress形式の本文を作成しました。記事はgit管理外の未公開下書きです。
本文は空白を除く可視文字7972字。実ソースのコード抜粋、バイナリの命令位置・サイズ、監査済みログとテスト固定期待値による画面例、WordPressブロック対応を照合しました。
コード・テスト・生成物・実装証拠JSONは変更せず、コードテストも再実行していません。
記事ロードマップとWORKLOGを更新。今回の記録はwp/codex-day43-article-evidence.json、報告はwp/codex-completion-report.md。
この記録の時点では、別プログラム起動の仕様決めが次の候補でした。以下は原稿作成前の実装記録です。

## Day 43の実装・検証完了（2026-11-06）

部品単体38ケースを確認してから、notes/line-storage.hをnotes/vm.cのsyscall 4/5へ統合しました。
固定名line.txtへ本文0〜63 byteを保存し、loadは検証後に置換。ファイルの失敗でもVMを停止しません。
入力0x500・編集0x600を維持し、新サンプルprograms/line-storage.asm / .binでsave / loadを操作します。
VM経由38ケース、入出力142ケース（既存行編集の継承75を含む）が通過しました。
178命令712 byte + 17文字列377 byte = 1089 byte、末尾の次は0x441<=0x500。
再アセンブル一致、ファイル本文一致、再起動時の空内容と明示load、失敗時保持、monitor復帰を確認しました。

確認済み（すべて終了コード0）:

```sh
make test-line-storage-parts
make test-line-storage
make test-line-copy test-line-editor test-command-split test-command-arguments
make test-small-asm test-small-asm-labels test-small-asm-strings
make run-asm-string all test test-monitor test-echo-command test-word-command-loop test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

既存8 / 75 / 14 / 74 / 57 / 44 / 52 / echo各54 / loop26とDay 40配置照合を維持しました。
別ビルドVMのmonitor・hello・保存/読み込み実行、xxd、既存ソースとbinの開始時ハッシュ保持も確認。
VM・Makefile・新規部品/テスト/asm/bin・仕様/解説/索引/README類を更新。旧サンプル・旧テスト・small-asm・writerは変更無し。
記事作成・公開・コミットは行っていません。以下は仕様確定以前の時点の記録です。

## Day 43の保存・読み込み仕様確定（2026-11-06）

会話でユーザーが推奨案の確定を承認し、[specs/043-line-storage.md](specs/043-line-storage.md) へ反映しました。
固定名line.txt、本文0〜63 byte、save / loadとsyscall 4/5、成功・失敗通知、読み込み失敗時の編集内容保持を確定。
直接上書きの保存途中で失敗した場合、旧ファイル保持を保証しない扱いも承認済みです。
最小仕様でユーザー判断を要する未決事項はありません。次はカードの規約に沿った部品確認・実装です。
今回は仕様確定と文書更新のみ。コードのテスト・生成物の再生成・原稿作成は行っていません。
以下の仕様案作成時の記録は、その時点の状態です。

## Day 43の保存・読み込み仕様案（2026-11-06）

未承認の具体案を [specs/043-line-storage.md](specs/043-line-storage.md) に記録しました。
推奨は固定名line.txtへのhostファイル用syscall、本文0〜63 byte、save / loadの明示操作、
成功・失敗の通知、読み込み失敗時の編集内容保持です。
直接上書き案では書き込み開始後の失敗時に旧ファイルの保持を保証しない点も判断対象です。
方式・保存先・容量・通知・失敗時の扱いとコマンド/syscall案はユーザー判断待ちです。
次はユーザーの判断を仕様カードへ反映すること。承認前に部品確認・実装へ進みません。
今回は仕様案と記録のみ。コードのテスト・生成物の再生成・原稿作成は行っていません。
監査用の報告はwp/codex-completion-report.mdへ保存します。

## Day 42の実装・検証完了（2026-11-04）

`programs/line-editor.asm` / `.bin`を追加。入力0x500とは別の0x600へ最大63 byteと終端0を保持します。
set / showで置換・表示し、set単独は次の行、区切りだけなら空内容。quitは保存せず終了し、再起動時は空です。
copy_lineの呼び出し規約を先に仕様へ追記し、コピー部品だけを8ケースで確認してから統合しました。
統合後は部品8・入出力75ケースが通過。147命令588 byte + 10文字列240 byte = 828 byte（末尾の次は0x33C）。

確認済み（すべて終了コード0）:

```sh
make test-line-copy test-line-editor
make test-command-split test-command-arguments
make test-small-asm test-small-asm-labels test-small-asm-strings
make run-asm-string
make all test test-monitor test-echo-command test-word-command-loop
make test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

既存14 / 74 / 57 / 44 / 52 / echo各54 / loop26ケース、Day 40配置照合を維持しました。
コピー元、コピー先前後の目印、レジスタ保持、短縮・空内容、上限、CRLF、EOF、NUL、UTF-8、
1000回の操作列反復、monitor復帰と再起動を確認。VM本体・small-asm・writer・旧サンプルと旧テストは変更無し。

仕様: `specs/042-line-editor.md`。解説: `test-code-explanations/042-line-editor.md`。
本文: `articles/unix-cafe-handmade-vm-22.txt`。
構成案: `articles/2026-11-04-vm-line-editor-042-outline.md`。
原稿はWordPress形式の未公開下書き・git管理外です。コード・数値・出力例・ブロック対応を照合しました。
監査用の開始状態・コマンド・生ログは `wp/codex-completion-report.md` と `wp/codex-day42-evidence.json`（git管理外）を参照。

以下は仕様整理時とDay 41以前の記録です。「未着手」「次」はその時点の状態を示します。

## Day 42の仕様整理（2026-11-04）

ユーザーが会話で承認したset / showの最小仕様を `specs/042-line-editor.md` に記録しました。
仕様でユーザー判断を要する未決事項はありません。入力と編集の領域を分け、同じ行の本文は最大59 byte、
次の行なら63 byte。set単独は次の行、区切りだけなら空内容、quitは保存せず終了し、再起動時は空です。

今回の作業は仕様整理までです。実装・部品確認・入出力テスト・第22回原稿は未着手。
文書変更のみのためコードのテストは実行していません。既存生成物は再生成・変更していません。
開始時の実物確認と証拠は `wp/codex-completion-report.md` に記録しています（git管理外）。
次は上記の段取りに従い、部品の規約を記述して確認してから統合します。
保存・画面制御・引用符の解釈・複数引数は引き続き後に回します。

## Day 41の完了内容

`programs/command-arguments.asm` / `.bin`を追加。半角空白でコマンド名と本文を分け、echo単独ではText>、区切りだけのechoでは空本文を表示します。先頭・区切りの空白を読み飛ばし、本文中・末尾は保持。help / quitの非空引数は拒否します。入力の63 byte上限・CR無視・LFまでの消費・EOF・NULの扱いは継承しています。

分割部品14ケース、入出力74ケースが通過。112命令448 byteと8文字列152 byteで計600 byte。末尾0x258は入力バッファ0x500より手前です。旧サンプル、VM本体、small-asm、writer、既存テストの期待値は変更していません。

確認済み（すべて終了コード0）:

```sh
make test-command-split test-command-arguments
make test-small-asm test-small-asm-labels test-small-asm-strings
make run-asm-string
make all test test-monitor test-echo-command test-word-command-loop
make test-asm-echo-command
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

既存件数はsmall-asm 57、labels 44、strings 52、echo各54、word-command-loop 26を維持。Day 40の配置照合も通過。

仕様: `specs/041-command-arguments.md`。解説: `test-code-explanations/041-command-arguments.md`。
本文: `articles/unix-cafe-handmade-vm-21.txt`。
構成案: `articles/2026-11-03-vm-command-arguments-041-outline.md`。
記事はWordPress形式の未公開下書き、従来どおりgit管理外です。コード・出力・ブロック対応を確認済みです。

以下はDay 40以前の完了記録です。

## Day 40の完了内容

`programs/asm-echo-command.asm` / `.bin`を追加しました。既存small-asmで70命令と8文字列を421 byteへ配置でき、絶対配置指示は不要でした。入力バッファは0x500〜0x53Fを維持しています。

`make test-asm-echo-command`で文字列参照8命令以外の命令byte、全8文字列、バッファとの非重複を確認し、writer版・asm版それぞれ54ケースが通過しました。`tools/test-echo-command.py`の任意の第2引数でバイナリを選べます。VM本体・small-asm・既存writerは変更していません。

仕様: `specs/040-asm-echo-command.md`。解説: `test-code-explanations/040-asm-echo-command.md`。
本文: `articles/unix-cafe-handmade-vm-20.txt`。
構成案: `articles/2026-11-01-vm-asm-echo-command-040-outline.md`。
記事はWordPress形式の未公開下書き、従来通りgit管理外です。実ソース・出力・ブロック対応を確認済みです。

以下はDay 39以前の完了記録です。記録中の「次」は当時の予定です。

## Day 39時点の記録

Day 39でsmall-asmに `.string "..."`、`.align 4`、MOVIのラベル参照を追加しました。文字列はASCIIと5種類のエスケープに限定し、終端0を自動追加します。引用符内の大小文字・記号は保持します。現在位置は出力byte数で数え、未整列の命令を拒否します。SYSCALL番号は数値のみです。

仕様: `specs/039-small-asm-strings.md`。解説: `test-code-explanations/039-small-asm-strings.md`。
サンプル: `programs/asm-string.asm` / `.bin`。4命令と12 byteの文字列で28 byte。Hello, VM! / CPU halted.を表示します。VM本体とwriterは変更していません。echoの.asm移行は未着手です。

確認済み:

```sh
make test-small-asm test-small-asm-labels test-small-asm-strings  # 57 + 44 + 52ケース
make run-asm-string
xxd programs/asm-string.bin
make all test test-monitor test-echo-command test-word-command-loop
./handmade-vm --self-test
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
```

文字列長変更、0〜3 byteの整列、エスケープ、引用符内のコメント記号、MOVI前後参照、20bit/1 MiB境界、構文エラー時の出力保持、VM出力を確認しました。Day 38のMOVIラベル拒否1ケースは受理ケースへ変更し、44ケースを維持しました。echo 54ケース、word-command-loop 26ケースも通過しています。

最新原稿: `articles/unix-cafe-handmade-vm-19.txt`。
構成案: `articles/2026-10-27-vm-small-asm-strings-039-outline.md`。
WordPress形式の未公開下書き。コード・出力例・ブロック対応を確認済み。構成案に公開設定とアイキャッチ用プロンプトがあります。記事は従来通りgit管理外です。

以下はDay 38時点の完了記録です。

Day 38でsmall-asmのラベル対応を追加しました。JUMP / JZ / JNZ / CALLIの宛先に名前を使えます。ラベル名はASCII英字か `_` で始まる英数字・`_` の最大63文字で、大小文字を区別しません。最大256定義、1行1定義。ラベルだけの行と命令を続ける行を許します。

2回の読み取りで前方参照を解決します。数値指定は維持し、MOVIとSYSCALLは数値のみ。重複・未定義・名前とアドレスの上限を検査します。構文やラベルエラー時は既存出力を保持します（最終コピーのI/Oエラー時は途中出力が残り得ます）。

仕様: `specs/038-small-asm-labels.md`。解説: `test-code-explanations/038-small-asm-labels.md`。
サンプル: `programs/asm-label-call.asm` / `.bin`。Day 37の数値版と同じ14命令・56 byteで、A / B / CPU halted.を表示します。VM本体とwriterは変更していません。

確認済み:

```sh
make test-small-asm test-small-asm-labels  # 57 + 44ケース
make run-asm-label-call
cmp programs/asm-memory-call.bin programs/asm-label-call.bin
make all test test-monitor test-echo-command test-word-command-loop
./handmade-vm --self-test
```

旧59ケースのうちラベル関係2件はラベル用テストへ移動しました。前方・後方参照、命令挿入後の参照先、名前・定義数・20bit境界、エラー時の出力保持、VM実行を確認しています。echoの54ケースとword-command-loopの26ケースも通過しています。

Day 38の原稿: `articles/unix-cafe-handmade-vm-18.txt`。
構成案: `articles/2026-10-26-vm-small-asm-labels-038-outline.md`。
WordPress形式の未公開下書きです。構成案に公開設定とアイキャッチ用プロンプトを記載し、本文のコード・出力例・ブロック対応を確認しました。記事と構成案は従来通りgit管理外です。

Day 37・第17回はLDB / STB / INC / CALLI / RETの構文対応を追加済み。仕様と解説は `037-small-asm-instructions.md`、原稿は `articles/unix-cafe-handmade-vm-17.txt`、構成案は `articles/2026-10-23-vm-small-asm-instructions-037-outline.md` です。

以下は前回までの完了内容です。

Day 36 `echo-command.bin` まで完了しています。

echoに完全一致するとText>で次の1行を読み、文字列とLFを表示してCommand>へ戻ります。コマンドと本文は0x500のバッファを共用します。本文のhelp / quitは文字列として表示します。入力は最大63 byte、CR無視、LFまで消費。途中EOFでは未完の本文を表示せず停止します。

確認: `make test-echo-command`（Python 3、54ケース）。仕様は `specs/036-echo-command.md`、解説は `test-code-explanations/036-echo-command.md`。実行は `make run-echo-command`。VM本体とDay 35の実装は変更していません。

第16回の原稿は `articles/unix-cafe-handmade-vm-16.txt`（WordPressブロック形式の未公開下書き）。構成案は `articles/2026-10-22-vm-echo-command-036-outline.md`。本文の出力例とブロック対応を確認済みです。

以下は前回までの完了内容です。

Day 35ではhelp / unknownの後にCommand>へ戻り、quitで終了します。入力は最大63 byteを保存し、超過分はLFまで読み捨てます。CRは無視（CRLF対応、CR単独では確定しない）。途中EOFは既存syscallで停止します。

確認: `make test-word-command-loop`（Python 3、26ケースの自動照合）。仕様は `specs/035-word-command-loop.md`、解説は `test-code-explanations/035-word-command-loop.md`。実行は `make run-word-command-loop`。

第15回のブログ原稿は `articles/unix-cafe-handmade-vm-15.txt`（Day 35、複数文字コマンドのループ）。前回の記事は `articles/unix-cafe-handmade-vm-14.txt`（Day 34、文字列比較の共通サブルーチン化）。記事15はWordPressブロック形式の下書きで、未公開です。

Day 34の記事構成案は `articles/2026-10-19-vm-word-command-subroutine-034-outline.md`。記事14の本文に合わせて構成を補完済みです。

Day 35の記事構成案は `articles/2026-10-20-vm-word-command-loop-035-outline.md`。記事15の本文を作成済みです。記事中の4つの出力例をVM実行と照合し、WordPressブロックの対応を確認しています。構成は手動実行、JUMPによる反復、63 byte上限後の読み捨て、CRLF、終端0、自動テストの順です。

Day 34では `tools/write-word-command-compare-bin.c` を追加し、入力と文字列比較をそれぞれCALLI/RETで呼びます。R1/R2に文字列の先頭を渡し、R0は一致なら1、不一致なら0。R0〜R4とzero flagは変更されます。

確認: `make test-word-command-compare`。仕様は `specs/034-word-command-compare.md`、解説は `test-code-explanations/034-word-command-compare.md`。

現在できること:

```text
notes/vm.c
  引数なしならhost側monitor modeを起動する
  引数ありなら外部バイナリを memory[0] から読み込んで実行する
  --self-test なら内蔵テストプログラムを実行する
  monitor modeでは Welcome to Handmade VM と > を表示する
  monitor modeでは入力された .bin を新しいVMへ読み込んで実行する
  monitor modeでは quit / q / exit で終了する
  SYSCALL 2 でhost標準入力から1 byte読んでR0へ入れる
  SYSCALL 3 でR0の下位8bitを改行なしで表示する

programs/hello.asm
  MOVI R0, 65
  SYSCALL 0
  HALT

programs/echo-char.asm
  SYSCALL 2
  SYSCALL 0
  HALT

programs/prompt-echo.asm
  MOVI R0, 62
  SYSCALL 0
  SYSCALL 2
  SYSCALL 0
  HALT

programs/one-char-command.asm
  > を表示して1文字読み、h / q / その他で分岐する
  h なら H を表示する
  q ならそのまま HALT する
  その他なら ? を表示する

programs/command-loop.asm
  > を改行なしで表示して1文字読み、h / q / Enter / space / その他で分岐する
  h なら H を表示してプロンプトへ戻る
  q なら HALT する
  Enter や space なら何も表示せず次の入力を待つ
  その他なら ? を表示してプロンプトへ戻る

programs/boot-message.bin
  命令列の後ろに0終端文字列を配置する
  起動時に Welcome to Handmade VM を表示する
  h なら help用文字列を表示してプロンプトへ戻る
  q なら終了メッセージを表示して HALT する
  tools/write-boot-message-bin.c で生成する

programs/line-buffer.bin
  Type a word, then Enter と > を表示する
  Enterまでの入力を memory[0x180] から1 byteずつ保存する
  最大63 byteまで保存し、最後に0 byteを書いて0終端文字列にする
  入力後に You typed: と保存した文字列を表示する
  tools/write-line-buffer-bin.c で生成する

programs/word-command.bin
  Command> を表示する
  Enterまでの入力を memory[0x500] から1 byteずつ保存する
  入力バッファを help / quit と1 byteずつ比較する
  help なら help用文字列を表示して HALT する
  quit なら終了メッセージを表示して HALT する
  その他なら Unknown command を表示して HALT する
  tools/write-word-command-bin.c で生成する

programs/word-command-subroutine.bin
  入力バッファ処理を CALLI / RET で呼ぶサブルーチンに分ける
  戻った後の help / quit / unknown 判定は Day 32 と同じ
  tools/write-word-command-subroutine-bin.c で生成する

tools/small-asm.c
  MOVI / SYSCALL / HALT / CMP / JUMP / JZ / JNZ / LDB / STB / INC / CALLI / RET を .bin へ変換する
```

## Day 39時点の次回予定（Day 40で完了済み）

ブログの順序は `articles/ROADMAP.md` に整理しています。Day 39で文字列・配置の最小表示例まで完了しました。次はechoの命令・文字列・0x500バッファを確認し、.asm移行に必要な配置規則を決めます。絶対配置指示はまだありません。引数分割・行編集・保存は後の段階です。

monitor modeはhost側の起動ランチャーであり、まだVM上のOSではありません。VM上のプログラムからhostファイルを開く仕組みは、今後の仮想ディスクやファイル読み込みsyscallのテーマです。

完了した仕様カードと個別テスト:

```text
manual/specs/024-syscall-read-char.md
notes/024-syscall-read-char-test.c
manual/test-code-explanations/024-syscall-read-char-test.md
```

完了した最小echoプログラム:

```text
programs/echo-char.asm
programs/echo-char.bin
manual/specs/025-echo-char.md
manual/test-code-explanations/025-echo-char.md
```

完了したプロンプト付きechoプログラム:

```text
programs/prompt-echo.asm
programs/prompt-echo.bin
manual/specs/026-prompt-echo.md
manual/test-code-explanations/026-prompt-echo.md
```

完了した1文字コマンド判定プログラム:

```text
programs/one-char-command.asm
programs/one-char-command.bin
manual/specs/027-one-char-command.md
manual/test-code-explanations/027-one-char-command.md
```

完了した1文字コマンドループプログラム:

```text
programs/command-loop.asm
programs/command-loop.bin
manual/specs/028-command-loop.md
manual/test-code-explanations/028-command-loop.md
```

完了した起動メッセージ表示プログラム:

```text
programs/boot-message.bin
tools/write-boot-message-bin.c
manual/specs/029-boot-message.md
manual/test-code-explanations/029-boot-message.md
```

完了した入力バッファ入口プログラム:

```text
programs/line-buffer.bin
tools/write-line-buffer-bin.c
manual/specs/030-line-buffer.md
manual/test-code-explanations/030-line-buffer.md
```

完了したmonitor mode:

```text
notes/vm.c
manual/specs/031-monitor-mode.md
manual/test-code-explanations/031-monitor-mode.md
```

完了した複数文字コマンド判定プログラム:

```text
programs/word-command.bin
tools/write-word-command-bin.c
manual/specs/032-word-command.md
manual/test-code-explanations/032-word-command.md
```

完了した入力サブルーチン版:

```text
programs/word-command-subroutine.bin
tools/write-word-command-subroutine-bin.c
manual/specs/033-word-command-subroutine.md
manual/test-code-explanations/033-word-command-subroutine.md
```

完了した複数文字コマンドループ:

```text
programs/word-command-loop.bin
tools/write-word-command-loop-bin.c
tools/test-word-command-loop.py
manual/specs/035-word-command-loop.md
manual/test-code-explanations/035-word-command-loop.md
```

完了したechoコマンド:

```text
programs/echo-command.bin
tools/write-echo-command-bin.c
tools/test-echo-command.py
manual/specs/036-echo-command.md
manual/test-code-explanations/036-echo-command.md
```

次の最初の成功条件: echoの配置を仕様カードへ整理し、.asmから生成したプログラムで既存echoと同じ入出力を確認する。

最小echoプログラムの確認:

```sh
cc notes/vm.c -o /tmp/handmade-vm
printf A | /tmp/handmade-vm programs/echo-char.bin
```

期待出力:

```text
A
CPU halted.
```

prompt-echoプログラムの確認:

```sh
cc notes/vm.c -o /tmp/handmade-vm
printf A | /tmp/handmade-vm programs/prompt-echo.bin
```

期待出力:

```text
>
A
CPU halted.
```

one-char-commandプログラムの確認:

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/one-char-command.asm programs/one-char-command.bin
cc notes/vm.c -o /tmp/handmade-vm
printf h | /tmp/handmade-vm programs/one-char-command.bin
printf q | /tmp/handmade-vm programs/one-char-command.bin
printf x | /tmp/handmade-vm programs/one-char-command.bin
```

期待出力:

```text
>
H
CPU halted.

>
CPU halted.

>
?
CPU halted.
```

command-loopプログラムの確認:

```sh
make
./handmade-vm programs/command-loop.bin
```

期待出力:

```text
>h
H
>x
?
>q
CPU halted.
```

自動確認する場合:

```sh
make test
```

boot-messageプログラムの確認:

```sh
make run-boot-message
```

期待出力:

```text
Welcome to Handmade VM
>h
Commands:
h: help
q: quit
>>q
Goodbye from Handmade VM
CPU halted.
```

line-bufferプログラムの確認:

```sh
make test-line-buffer
```

期待出力:

```text
Type a word, then Enter
>You typed: help
CPU halted.
```

word-commandプログラムの確認:

```sh
make test-word-command
make test-word-command-quit
make test-word-command-unknown
```

期待出力:

```text
Command> Commands:
help: show help
quit: quit
CPU halted.

Command> Goodbye from Handmade VM
CPU halted.

Command> Unknown command
CPU halted.
```

入力サブルーチン版の確認:

```sh
make test-word-command-subroutine
```

`help` / `quit` / その他の出力は `word-command.bin` と同じです。

monitor modeの確認:

```sh
make test-monitor
```

期待出力:

```text
Welcome to Handmade VM
>A
CPU halted.
>Type a word, then Enter
>You typed: help
CPU halted.
>Goodbye from Handmade VM
```

内蔵テストの確認:

```sh
./handmade-vm --self-test
```

期待出力:

```text
A
VM flow complete.
CPU halted.
```

入力・比較サブルーチンを使うループはDay 35で完了しました。Day 36ではechoの追加まで完了しました。Day 37でsmall-asmの5命令対応、Day 38でラベル対応、Day 39で文字列と整列まで完了し、次はechoの.asm移行へ進みます。

## 作業方針

新しい命令やVM機能を追加するときは、次の流れを守ります。

```text
1. 仕様カードを書く
2. notes/NNN-name-test.c で部品として小さく確認する
3. 問題なければ notes/vm.c へ統合する
4. programs/*.bin をVMから起動して確認する
5. 情報ごとの記載先に従い、必要な文書を更新する
```

詳しい学習フローは [../HANDWRITING_GUIDE.md](../HANDWRITING_GUIDE.md) を見ます。

作業終わりには [DOC_UPDATE_CHECKLIST.md](DOC_UPDATE_CHECKLIST.md) を見て、周辺ファイルの更新漏れを確認します。

命令番号やfieldは [instruction-types.md](instruction-types.md) と [reference/instruction-fields.md](reference/instruction-fields.md) を基準にします。

## articles/ の扱い

articles/の扱いの正本は[Codex指示書 第3節「articles/ の扱い」](../wp/指示書/codex指示書.md#articles-の扱い)を参照してください。

## 再開時の確認

まず作業ツリーを確認します。

```sh
git status --short
```

既存の hello バイナリを確認します。

```sh
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm programs/hello.bin
```

期待出力:

```text
A
CPU halted.
```

small assembler から生成したバイナリも確認します。

```sh
cc tools/small-asm.c -o /tmp/small-asm
/tmp/small-asm programs/hello.asm /tmp/hello-small-asm.bin
/tmp/handmade-vm /tmp/hello-small-asm.bin
```

期待出力:

```text
A
CPU halted.
```

Day 24の個別テストを確認する場合は、標準入力をpipeします。

```sh
cc notes/024-syscall-read-char-test.c -o /tmp/024-syscall-read-char-test
printf A | /tmp/024-syscall-read-char-test
```

`tools/write-hello-bin.c` に触る場合は、次も確認します。

```sh
cc tools/write-hello-bin.c -o /tmp/write-hello-bin
/tmp/write-hello-bin
xxd programs/hello.bin
/tmp/handmade-vm programs/hello.bin
```

## 注意

教材の境界と自作方針の正本は[ROADMAP.md「Goal」](../ROADMAP.md#goal)を参照してください。
