# Documentation Update Checklist

このチェックリストは、実装や文書更新の最後に、関連ファイルの更新漏れを確認するために使う。

Codexは、コード変更、サンプル追加、ツール追加、記事更新を行ったターンの最後に、このファイルを確認する。

## 情報ごとの記載先

| 情報 | 詳細を更新する文書 | その他の文書での扱い |
|---|---|---|
| 実装の現在地・次の候補 | [ROADMAP](../ROADMAP.md#current-status) | README・manual索引・命令追加ガイドライン・HANDOFFはリンクで案内し、現在地の詳細を重複掲載しない |
| VMの起動・サンプルの操作・再生成・テスト手順 | [programs/README](../programs/README.md) | トップREADMEは概要と各手順へのリンク。manual索引はDayごとの仕様・解説への案内 |
| 命令・syscall・各段階の仕様 | specs/とinstruction-types.md | 実装段階ごとの規約を保持する |
| 作業再開に必要な確認・成果物の所在 | HANDOFF.md | 現在地はROADMAPを参照する |
| 過去に行った作業と検証結果 | WORKLOG.mdと日付付きの記録 | 作業当時の状態として保持し、現在の説明に合わせて書き換えない |

## 公開用文書と作業記録の書き分け

公開用の仕様・解説・README等には、ユーザーの承認、推奨項目やDay番号の承認、監査対応の経緯、作業指示待ち、記事・公開・コミットの判断を載せない。機能・規約・設計理由・技術的な検証条件と結果を記載し、内部の進行管理はHANDOFF・WORKLOG・wp配下の作業記録に残す。仕様案の未確定事項は明示するが、確定済み文書に承認経緯を残すこととは区別する。不具合の原因・修正内容・検証した版の区別など、技術上必要な情報は残す。

公開用文書を更新したら、冒頭・見出し・表・作業手順・末尾を通して内部向け文言の再混入を確認する。

## 作業ごとの確認対象を決める

着手時に該当する節を読み、実ファイル名で確認対象を控える。終了時は各対象の更新有無・理由・根拠を完了報告へ記す。成果物の所在・到達点・再開手順に必要な記録を、依頼文に名前がないだけで省略しない。

| 作業 | 確認する文書 | 更新が必要になる条件 |
|---|---|---|
| 機能・サンプルの追加/変更 | 仕様・解説・README・programs/README・manual索引・HANDOFF・WORKLOG・技術ROADMAP | 動作、入口、生成物、到達点、次の工程が変わったとき |
| 記事の新規作成/主題・到達点の変更 | 本文・構成案・articles/ROADMAP.md・ROADMAP.md・manual/HANDOFF.md・manual/WORKLOG.md | 本文の所在、作成済みの回、実装との対応、次の候補を記録するとき |
| 記事の局所修正/リンク/公開設定 | 指定記事・構成案と、その変更を記録する現在の記録 | 記録された内容や現在値が変わるとき。作成当時の測定値は日付/対象版を明記して保持する |
| 進行方針/工程見積もり | 技術ROADMAP、HANDOFFの参照先、WORKLOG（記事の進行も変わる場合は記事ROADMAP） | 採用した順序、完了/未着手、次の候補や見積もりが変わるとき |

「確認する」は全件を形式的に編集することではない。確認して更新不要なら、合致した記述と理由を残す。別の成果物や未承認の仕様へは広げない。過去のWORKLOG本文や依頼外の過去記事を、現在の説明に合わせて書き換えない。

## 最初に確認すること

```sh
git status --short
git diff --stat
git diff --name-only
```

確認すること:

```text
意図しないファイルが変更されていないか
新規ファイルがgit管理対象に入るべきものか
articles/配下のファイルはgit管理対象外か
```

`articles/` はブログ用の下書き置き場で、意図的にgit管理外にしている。記事ファイルを作成・更新しても、git管理に入れるかどうかを毎回ユーザーへ確認しない。

## 命令を追加したとき

必ず確認するファイル:

```text
manual/specs/NNN-name.md
notes/NNN-name-test.c
manual/test-code-explanations/NNN-name-test.md
manual/instruction-types.md
manual/README.md
README.md
notes/vm.c
manual/HANDOFF.md
```

必要に応じて確認するファイル:

```text
HANDWRITING_GUIDE.md
manual/NEXT_INSTRUCTION_GUIDELINES.md
manual/reference/instruction-fields.md
programs/README.md
programs/*.bin
tools/*
```

確認すること:

```text
命令番号 type/op が一覧と一致しているか
仕様、テスト、解説で命令名と番号が一致しているか
notes/vm.c に統合した場合、個別テスト後に統合VMでも確認したか
programs/README.md に必要な実行・再生成・テスト手順があり、トップREADMEから参照できるか
ROADMAP.md の現在地・次の候補が実作業と一致しているか
manual/HANDOFF.md の再開手順・記録の参照先と、manual/WORKLOG.md の作業履歴が適切か
```

## VM機能を追加したとき

例:

```text
外部バイナリローダー
trace
debug dump
実行オプション
```

必ず確認するファイル:

```text
manual/specs/NNN-name.md
notes/NNN-name-test.c
manual/test-code-explanations/NNN-name-test.md
notes/vm.c
README.md
manual/README.md
manual/HANDOFF.md
```

必要に応じて確認するファイル:

```text
manual/instruction-types.md
HANDWRITING_GUIDE.md
ROADMAP.md
programs/README.md
tools/*
```

確認すること:

```text
その機能が命令なのかVM起動機能なのかを分けて書いたか
引数や使い方をprograms/README.mdに記載し、README・manual索引から必要な案内があるか
失敗時の動作を仕様に書いたか
既存の引数なし実行が壊れていないか
```

## programs/*.bin を追加または変更したとき

必ず確認するファイル:

```text
programs/README.md
README.md
manual/HANDOFF.md
```

必要に応じて確認するファイル:

```text
tools/*
manual/specs/*
manual/test-code-explanations/*
```

確認すること:

```text
xxd programs/name.bin で中身を確認したか
cc notes/vm.c -o /tmp/handmade-vm を実行したか
/tmp/handmade-vm programs/name.bin で期待出力を確認したか
その .bin を再生成する方法があるか
```

## tools/* を追加または変更したとき

必ず確認するファイル:

```text
tools/*
README.md
manual/README.md
manual/HANDOFF.md
```

必要に応じて確認するファイル:

```text
programs/README.md
manual/specs/*
manual/test-code-explanations/*
```

確認すること:

```text
ツールの入力と出力が対象の解説から分かり、サンプルの生成・実行手順はprograms/README.mdにまとまっているか
生成物をVMで実行して確認したか
一時出力は/tmp、残すサンプルはprograms/に置いているか
tools/* の解説を manual/test-code-explanations/ に置く場合、notes/*-test.c ではないことが分かる説明になっているか
```

## 記事ファイルを変更したとき

対象:

```text
articles/*
```

作成手順:

- 新規記事では記事一覧・記事ROADMAPの記事進行・技術ROADMAPの現在地・HANDOFFの参照先・WORKLOGの作成記録まで確認する。技術ROADMAPの到達点と食い違う場合は、その作業で変わった事実に限って更新する。
- 構成案などのMarkdownファイルにタグを記載するときは、半角カンマ `,` で区切る（例: `C言語,自作VM,低レイヤ`）。読点 `、` は区切りに使わない。

確認すること:

```text
公開済み記事なら、ユーザーが指定した箇所以外を変更していないか
articles/はgit管理対象外なので、git diffに出ない前提で直接内容を確認したか
記事内の次回予告がROADMAP.mdと矛盾していないか
Markdownファイルのタグ欄が半角カンマ区切りになっており、区切りに読点「、」が残っていないか
```

`articles/` をgit管理へ入れる案内は、ユーザーから明示的に求められた場合だけ行う。

## 終了前の標準確認

コードやツールを変更した場合:

```sh
cc notes/vm.c -o /tmp/handmade-vm
/tmp/handmade-vm --self-test
/tmp/handmade-vm programs/hello.bin
```

`tools/write-hello-bin.c` に関係する場合:

```sh
cc tools/write-hello-bin.c -o /tmp/write-hello-bin
/tmp/write-hello-bin
xxd programs/hello.bin
/tmp/handmade-vm programs/hello.bin
```

個別テストをまとめて確認する場合:

```sh
for f in notes/*-test.c; do out="/tmp/$(basename "$f" .c)"; cc "$f" -o "$out" || exit 1; "$out" >/tmp/handmade-vm-test-output || exit 1; done
```

標準入力が必要なテストを含めて確認する場合:

```sh
for f in notes/*-test.c; do out="/tmp/$(basename "$f" .c)"; cc "$f" -o "$out" || exit 1; case "$f" in *024-syscall-read-char-test.c) printf A | "$out" >/tmp/handmade-vm-test-output || exit 1 ;; *) "$out" >/tmp/handmade-vm-test-output || exit 1 ;; esac; done
```

## コミット前チェック

```sh
git status --short
git diff --stat
git diff --cached --stat
```

確認すること:

```text
ROADMAP.md の現在地・次の候補が実作業と一致しているか
manual/HANDOFF.md が再開手順・記録の所在を示し、現在地はROADMAP.mdを参照しているか
programs/README.md に必要な実行手順があり、トップREADMEは概要とリンクになっているか
manual/NEXT_INSTRUCTION_GUIDELINES.md が現在地を重複掲載せず、ROADMAP.mdを参照しているか
不要な一時ファイルや実行ファイルがgitに入っていないか
```

## 今回の企画で守ること

```text
既存教材は、組み合わせて使う部品ではなく参考資料
まず部品テスト
問題がなければ統合VMへ実装
最後にVMからprograms/*.binを起動して確認
作業終わりに「情報ごとの記載先」に従って必要な文書を確認・更新する
HANDOFFの更新は再開手順・参照先が変わる場合に行い、全件を形式的に編集しない
```
