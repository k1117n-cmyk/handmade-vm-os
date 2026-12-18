# Worklog

このファイルは、過去に実際に行った作業を残すためのログです。

次回再開に必要な短い情報は [HANDOFF.md](HANDOFF.md) に置きます。

## Day 53・第35回の改稿版の再レビューで合格（2026-12-18）

指摘7点と追加修正5か所の再レビューを受領し、合格・指摘無しとなった。レビュー側でコード抜粋9か所の実装との一致、コード・実演出力の全38ブロックが修正前と一致、再生成原稿と現行原稿の完全一致、可視29,855字・205ブロック・h2見出し9件、構成案と進行記録の更新内容を確認した。技術レビューは完了し、原稿の追加修正は不要。この節の追加と状態更新のほかに、原稿・構成案は編集していない。WordPress実画面の確認と公開は未実施で、ユーザーが担当する。

## Day 53・第35回の改稿版の技術レビュー指摘を修正し、記録を更新（2026-12-18）

改稿版の技術レビュー（条件付き合格）の指摘7点をClaudeが修正した。要求領域の未使用部分の0検査は先頭96 byteだけ、IDを渡すのはPUT_BODY・BEGIN_SAVE・COMMIT_SAVE・METAだけ、記事中のPythonはヘッダの予約領域と名前の余白を検査しない、本文を取り戻せるのは完成した記録が残っている場合、fsyncで確かめるのはOSが返した同期結果までで単一VM・単一更新者が前提、エディターのFS部品は第32回のFSを省コード化・作業域移動したものでSYSCALL 14/15の呼出し規約を維持、DETAILの段階で原因を見分けるのはDETAILが成功した場合。各点を実装・仕様と照合し、同種の言い過ぎ5か所（fsync後の「ディスクに書き出し」3か所、「第32回のFSそのまま」2か所）も直した。可視29,221字・204ブロックから29,855字・205ブロック、h2見出し9件は維持。コード抜粋9か所が実ソースと一致し、実演出力とPythonスクリプトがCodexの実演記録と一致することを再確認した。ユーザー依頼原文「このまま治してください」により、構成案の見出しを本文に合わせ、技術ROADMAP・記事ROADMAP・HANDOFF・このWORKLOGに改稿後の値を記録した。改稿前の値は作業実績として残し、第36・37回の担当範囲と各回約15,000字の方針は変えていない。修正の確認、WordPress実画面の確認と公開は未実施。

## Day 53・第35回を初読者向けに改稿（2026-12-18）

ユーザー依頼原文「このファイルを初めて見たひとが、初見で詰まらずに読めるように、わかりやすい説明と自然な日本語にしてください。」により、[第35回のWordPress用本文](../articles/unix-cafe-handmade-vm-35.txt)をClaudeが改稿した。可視20,178字・186ブロックから可視29,221字・204ブロックへ更新し、導入を見出し無しにして本文記録の節を2つに分けた（h2見出しは9件のまま）。保存の5段階の表、SYSCALL 16の操作番号と要求領域の表、asm各行・odの各byte・rh_begin_save・rh_commit・ブロック配置・Pythonの検査項目の表、fsync・linkat・renameatの説明、媒体欠落時のls -Aとod -j 64を加えた。入力はsave.inにまとめた。実演出力・IDはCodexの実演記録（ID 28f6367a74815abf / df7287e578cea399）をそのまま使い、同じコマンドをClaudeが別ディレクトリで再実行して、ID以外が同じ結果になることを確認した。改稿元・生成スクリプト・再実演ログは `wp/claude-article35-rewrite-20261218/`。字数と構成は同日にユーザーが了承した。

## Day 53・第35回の本文監査指摘3点を修正（2026-12-18）

条件付き合格の指摘3点を本文と生成元に反映した。第6節の媒体長さ検査、第7節の確定不明時の案内、第8節のMETAの結果による誤判定例を訂正。可視20,014字から20,178字へ変更、9節・186ブロック・35コード例は維持。4段落のみ差分があること、実装の該当箇所、再生成結果との一致を確認。差分と検証スクリプト・実行出力は `wp/codex-article35-review1-20261218/`。前回記事リンクと字数はユーザー判断として保留。再監査・実画面確認・公開は未実施。

## Day 53・第35回の本文を作成（2026-12-18）

[第35回のWordPress用本文](../articles/unix-cafe-handmade-vm-35.txt)を作成。可視20,014字・9節・186ブロック。専用ディレクトリでの正常保存（ID 28f6367a74815abf）ではbody.rec 77 byte、before/after各8,256 byteを実測し、独立に作成した記録期待値と全byte一致、保存前後で変更されたのはblock 1の10 byte、block 2の13 byteと確認した。媒体欠落の実演（ID df7287e578cea399）はSave failed.、本文保持、正常なbody.recのみを確認。ソース抜粋、実演ログ、構成案見出し、WordPressブロック対応を照合。証拠は `wp/codex-article35-body-20261218/`。本文レビュー・WordPress実画面確認・公開は未実施。

## Day 53・第35回の構成案を作成（2026-12-18）

[第35回の構成案](../articles/2026-12-18-vm-disk-save-recovery-053-outline.md)を作成。9節・約15,000字を目安に、保存時の3記録、hostとVMの分担、FS更新、置換・同期・照合、結果通知の理由を順に配置した。仕様・実装・既存故障注入テストの定義を静的照合し、本文での正常保存・媒体欠落の実演と記録比較の計画を記載した。開始記録・差分・確認結果は `wp/codex-article35-outline-20261218/`。本文・公開は未実施。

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
