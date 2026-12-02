# Day 53: 自作FSと複数行editorの接続（段階L4・仕様案）

## 状態・対象・完了条件

2026-12-02の仕様案。共通仕様はDay 50に従う。段階固有の詳細未決事項は下記に残す。
編集・保存・終了・再起動・明示loadによって、同じ行数・各行のbyte列・空行を復元できることを完了条件とする。

## 基準と保持する約束

[機械状態](000-machine-state.md)、[Day 49](049-multiline-storage.md)、
[Day 50仕様のL全体設計・共通規約](050-block-storage.md)を基準にする。
既存ISA/syscall/サンプルとDay 49の規約を保持する。L共通の13仕様項目・配置・検証計画はDay 50仕様を参照する。
段階別カード: [50: L1](050-block-storage.md) / [51: L2](051-disk-directory.md) / [52: L3](052-fixed-slot-filesystem.md) / [53: L4](053-disk-multiline-editor.md)。

## L4: editorとの接続

新programs/disk-multiline-editor.asm/.binを直接/monitorで起動する。
Day 49のコマンド・8行×64 byteスロット・LF変換・失敗時保持を引き継ぐ。
save/load [name]はFS部品put/getを呼び、既定lines.txt・明示名は操作ごと・起動時0行・自動load/saveなし。
同名hostファイルを12/13で読むfallbackは設けず、旧stored-multiline-editorはそのまま残す。
不正/未初期化媒体はSave failed./Load failed.として続行し、editor内でformatしない。

get成功後も実長範囲だけを別の行列へ復号し、LF/行数/行長/CR/NULの全検査後だけ本文を反映する。
媒体のI/O/形式が正常でも、ファイルの行形式が不正ならLoad failed.で本文を保持する。
0行・空行・末尾空行・最大512 byteの区別をそのまま保つ。

## 詳細未決事項と検証

FS呼出しを含む命令/定数配置の収容確認、scratch/最大CALLI段数、K2継承ケースとFSケースの内訳、生成物サイズ。
上記は実装前に具体化する。本カードの内容だけを根拠に未決事項を実装で確定しない。
検証は[Day 50仕様の共通検証計画](050-block-storage.md)のL4対象ベクトルと既存回帰を適用する。
新テスト・bin・媒体は未作成で、件数・サイズ・再アセンブル一致の実測結果はまだない。

## 記事との対応・対象外

第33回への仮配分。記事の目的・実演・後続へ分ける内容は`articles/ROADMAP.md` のL記事配分節を参照する。
L全体の対象外はDay 50仕様に従い、常駐OS・shell接続・画面編集を追加しない。
