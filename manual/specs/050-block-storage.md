# Day 50: 仮想ディスクのブロック入出力（段階L1）

## 状態・対象・完了条件

Day 50は、以下の規約でブロック入出力を実装する。
対象はL1のブロック入出力。512 byteを指定blockへ保存し、VMを起動し直して全byte復元できることを完了条件とする。
ファイル名管理・FS初期化・editor接続は後続カードへ分ける。
本カードにはL1固有の規約と、後続カードが参照するL全体の設計方針・13項目の共通仕様を記す。

## L全体の設計方針・成功条件

[機械状態](000-machine-state.md)と[Day 49](049-multiline-storage.md)を基準に、
hostの名前付きファイルサービスから、VMが名前と保存場所を管理する構成へ進む。
以下はLの共通規約とL1の実装規約である。L2〜L4の詳細規約は各カードに分ける。

L全体の成功条件は、VM上のプログラムがディレクトリを解釈し、名前を指定して最大512 byteを保存・復元・削除でき、
新しい複数行editorでも保存後の再起動・明示loadによって同じ行列を復元できること。
FSの名前検索・ファイル長・空き項目・LF形式はVM側で解釈する。L1〜L3のhostサービスはブロック転送を行う。
L4の明示的な復旧サービスでは、下記の適用範囲に沿って媒体コピー・記録メタデータ検査・host入出力・全体置換もhost側が担当する。FS内の名前検索と配置判断はVM側に置く。
OS常駐化はMで扱う。LのFS処理は各サンプルへ組み込むVM命令列のサブルーチンである。

## 保持する約束と対象外

- メモリ1 MiB、R0〜R7、PC初期値0、SP初期値0x100000、既存ISA/assemblerを保持する。
- 既存SYSCALL 0〜6・8〜13と未実装7、既存shell/editor群の起動先・asm/bin/テストを変更しない。
- Day 49の8行×各63 byte、本文＋LF、0行=0 byte、空行=LF、全検査後load反映を継承する。
- 既存のhostファイルと仮想ディスク内の同名ファイルは別の保存対象。自動移行・自動変換しない。
- 階層ディレクトリ、可変長領域割当て、FAT、inode、ジャーナル、複数writer、マルチタスク、
  OS常駐サービス、shell起動名転送、raw mode/画面制御、容量拡大は対象外。
- atomic saveとfsyncはL1〜L3と通常のSYSCALL 14/15では対象外。L4の新しい明示サービスだけに、次節の媒体コピー・全体置換・同期の規約を適用する。
- 新規ISAは追加しない。乗算・除算・大小比較・bit演算の新命令を前提とせず、既存命令のループとbyte処理で実装する。

### L4の復旧サービス適用範囲（2026-12-04）

[保存失敗からの復旧規約](053-disk-editor-recovery.md#host-detail-proposal)のT1〜T6に沿い、SYSCALL 16を管理入口とする。明示選択したVMだけ14/15をhost側の媒体コピーへ接続し、通常状態の14/15は従来どおりdisk.imgを扱う。新入口を利用しない旧サンプルと、L1〜L3の実装規約・テスト・生成物は保持する。

新editorのsave経路は本文記録と保存前媒体を確保し、コピー上のFS更新と更新後媒体の記録・一時媒体の検査を経て全体置換する。ファイル/ディレクトリ同期、置換前失敗時の媒体保持、公開/置換後の確定不明、明示復元と保証境界は復旧規約に従う。通常の14/15単独を耐障害化したとは扱わない。

この範囲はL4の仕様であり、新サービスの実装・host対応検証・復旧検証は未着手。操作別契約の具体化はT7の確認計画に従う。[復旧hostサービス](053-recovery-host-services.md)は2026-12-04にH1の正式名/番号を規約とした既存Day 53/L4の補助カードであり、H2の入力/出力契約は2026-12-04に規約とし、H3の状態/所有契約は2026-12-04に規約とし、H4の故障/公開/削除応答は2026-12-04に規約とし、H5は2026-12-04に確認計画とし未実行、H6の部品境界/資源確保は2026-12-04に規約とし、C1の公開関数/所有権は2026-12-04に規約とし、C2の内部構造/処理境界は2026-12-04に規約とし、C3の共通helperは2026-12-04に規約とし、C4の故障対応表は2026-12-04に規約とし、C5のhost API対応は2026-12-04に規約とし、C6の故障注入方式は2026-12-04に規約、固定ケース台帳/照合は未実行の確認計画とするとして確定済みのT1〜T6と区別する。

## 段階と完了条件

実装はDay 50〜53に対応する。第30〜33回は記事の配分案。各段階で部品確認から統合・生成物/回帰検証へ進める。
各段階の仕様カードは下記の全体規約を基準とする。部品ABI・正確な画面文言・テストベクトルの
未決の詳細は実装前に各カードで定義し、実装中の判断で補わない。

| 段階 | Day | 成果物 | 完了条件 | 記事案 |
|---|---|---|---|---|
| L1 ブロック転送 | 50 | hostブロック部品、新14/15、イメージ作成ツール、block-demo | 512 byteを書き、別VM起動で同じブロックを全byte復元。FS未実装 | 第30回 |
| L2 配置とディレクトリ | 51 | VM側format/mount/一覧部品、新fs-inspect | 初期化、形式検査、名前と長さの一覧。固定fixtureの一覧も確認 | 第31回 |
| L3 名前付きファイル操作 | 52 | VM側put/get/remove部品、新fs-console | 新規/上書き/読込/削除/再利用、満杯と失敗時保持。自作FSの最小成立 | 第32回 |
| L4 editor接続 | 53 | 新disk-multiline-editor | 8行×各63 byteを保存・再起動・明示loadして同じ行列を復元 | 第33回 |

### 各段階と記事の境界

第30回に対応するL1は、ブロック番号を指定した512 byteの保存と、VMを起動し直した後の全byte復元までを扱う。
この段階では名前によるファイル管理を行わず、自作FSの完成とは扱わない。
第31回に対応するL2は、媒体の初期化・配置・ディレクトリの検査と名前一覧までを扱う。
一覧用fixtureを読めることと、利用者が新しいファイルを保存できることを区別する。
第32回に対応するL3は、VM側で名前を検索し、保存・読み込み・削除・空き項目の再利用を行うところまでを扱う。
ここで名前付き操作を持つ最小FSが成立する。
第33回に対応するL4は、そのFSを新しい複数行editorへ接続し、編集・保存・再起動・明示loadで同じ行列を復元するところまでを扱う。
L全体の完了条件はL4までを含み、shell接続・常駐OS・画面編集は後の段階へ分ける。

実装の段階と記事の区切りは区別し、各段階の成功条件を独立に検証する。

段階別カード: [50: L1](050-block-storage.md) / [51: L2](051-disk-directory.md) / [52: L3](052-fixed-slot-filesystem.md) / [53: L4](053-disk-multiline-editor.md)。

## 共通仕様と設計理由

次の13項目をLの共通規約とする。

| # | 項目 | 仕様 | 比較案・理由 |
|---|---|---|---|
| 1 | 工程・記事 | L1〜L4の4段階、Day 50〜53に対応。記事は第30〜33回の配分案 | 3回へ圧縮すると名前管理と保存失敗、またはFSとeditorの説明が重なる |
| 2 | 媒体 | hostの固定名disk.img、512 byte×16ブロック=8192 byte | 大容量・可変長媒体より全byte照合しやすい |
| 3 | 媒体の作成 | host補助ツールで未存在ファイルだけを8192個の0で新規作成 | VMによる暗黙作成や自動切詰めは誤操作を見落としやすい |
| 4 | host入口 | SYSCALL 14=1ブロックread、15=1ブロックwrite、R0=領域/R1=番号、戻りR0=0/1 | 名前や長さをhostへ渡す方式ではVM側FSの責務が見えにくい |
| 5 | 失敗時保証 | readは全検査/close後反映。writeの失敗時は媒体内容不定、VMメモリ保持 | トランザクション導入は別の仕組みになる |
| 6 | 媒体配置 | block 0=header、1=8項目のdirectory、2〜9=各項目の専用data、10〜15=予約 | 可変割当て/bitmapを導入せず、項目番号から保存先が決まる |
| 7 | 名前・長さ | 046と同じ名前1〜31 byte、最大8ファイル、各0〜512 byte | K2最大512 byteをそのまま1ブロックに収める |
| 8 | 表現・検査 | 64 byte項目とBE長さ、全directoryを毎操作検査。重複名等を拒否 | host構造体の直列化や部分検査では配置・失敗時の説明が曖昧になる |
| 9 | ファイル操作 | VM側put/get/remove。新規は最小の空き項目、上書きは同じ項目 | rename・可変割当て・追記は追加しない |
| 10 | 初期化 | VM側の明示mkfs YES。header無効化→本体消去→headerを最後に書く | 自動formatは破損と未初期化を区別せずデータを消してしまう |
| 11 | editor | 新サンプルを直接/monitor起動。save/load [name]、既定lines.txt | 旧サンプル差替えやshell接続を同時に行わない |
| 12 | コード・配置 | VM側FSサブルーチンを各新サンプルへ組込み。L1〜L3は末尾の次<=0x4000、FS作業0x4000〜0x47FF。L4は末尾の次<=0x5000、FS作業0x6000〜0x67FF | 常駐OS・動的リンク・assembler拡張はM以前に追加しない。L4専用の配置は053 D2に従う |
| 13 | 異常・運用 | 単一writer、媒体毎操作open/close、I/O失敗後はcacheを再利用しない。クラッシュ耐性なし | 常時openや複数プロセス同期は別設計が必要 |

## L1: ブロック装置のABIとI/O

### 媒体と作成

固定名disk.imgはhostの作業ディレクトリ直下。symlinkや大文字小文字は通常のhostファイル操作に従う。
この名前は既存サンプルが明示指定できるhost名でもあるため、同じ作業ディレクトリで旧saveへdisk.imgを指定しない。
隔離機構は追加しない。読者はローカルの作業ディレクトリ（リポジトリ直下）でdisk.imgを使い、
VMのコマンドと通知で結果を確認する。一時ファイルを作って手動解析する操作を必須にしない。
自動テストの隔離用一時ディレクトリは読者の操作手順と区別し、既存ファイルを保護する。

作成ツールはtools/create-disk-image.c、出力先は引数で1パスを明示し、既存パスへは失敗する。
exclusiveな新規作成で8192 byteを書き、write/close結果を検査する。途中失敗の部分ファイルは自動削除せず失敗を通知する。
作成はブロック装置の準備であり、全0イメージはFSとしては未初期化。実装時の操作手順はprograms/READMEへ置く。
通常read/writeは媒体を新規作成・拡大・切詰めしない。サイズが8192 byte以外なら失敗する。

### レジスタ・メモリ

| 項目 | 14: read block | 15: write block |
|---|---|---|
| R0入力 | 転送先512 byteの先頭 | 転送元512 byteの先頭 |
| R1入力 | ブロック番号0〜15 | 同左 |
| 成功 | R0=0、512 byteを反映 | R0=0、指定blockへ512 byte保存 |
| 失敗 | R0=1、全VMメモリ保持 | R0=1、全VMメモリ保持。媒体の旧内容保持は保証しない |

R1〜R7、SP、zero flag、running、is_childを保持し、fetch後のPCから続ける。通知をhostから出さない。
子VMでも同じ規約を使えるが、複数VMの並行writeは保証しない。
命令byteは14=60 00 00 0E、15=60 00 00 0F。7は使用しない。

R1<16と、R0<=memory_sizeかつ512<=memory_size-R0を先に検査する。
VMでは最大先頭0xFFE00、0xFFE01・0x100000・UINT32_MAXは拒否する。無効入力ではopenしない。
ブロック位置は番号を検証した後だけhost側で512×番号と求める（最大7680）。
writeは転送元をhost一時512 byteへコピーしてから媒体を開く。

readはrb、writeはr+bでopen。seek末尾/位置取得でサイズを照合し、指定blockへseekする。
readは512 byte全量・ferrorなし・close成功後だけVMへコピーする。
writeは512 byte全量・ferrorなし・close成功をすべて満たした場合だけ成功とする。
open成功後はseek/size/read/write等の失敗でもcloseを1回実行し、close失敗も操作失敗にする。
自動再試行・fsync・atomic replaceは行わず、サイズ検査後の外部変更も保証しない。

host部品はnotes/block-storage.h。read_block/write_blockはmemory、size、address、blockを引数に取り0/1を返す。
名前の検索・FSの形式検査・行変換を部品へ入れない。
block-demo.asm/.binはblock 15を使う新サンプルとし、write/read/quitで固定の512 byteパターンを保存/照合する。
パターンは00〜FFを2回連結したbyte列。readは書込をせず全byte照合し、別起動でreadだけ行えるようにする。
入力規則とstdout全文・buffer/stack配置は、本カードの「L1の詳細規約と検証」に示す。L1はまだファイル名を持たない。

## L1の詳細規約と検証

### L1の詳細仕様

以下の9項目をL1の実装規約とする。L1に仕様上の未決事項はない。

| # | 項目 | 詳細規約 | 比較・理由 |
|---|---|---|---|
| D1 | 読者の入口 | makeでVM/assembler/作成ツール/block-demoを用意し、作業ディレクトリ直下のdisk.imgで実行 | 別ディレクトリへの移動や一時媒体の手動解析を不要にする |
| D2 | 作成ツール | tools/create-disk-imageに出力パスを1つ必須で渡す。新規作成のみ、既存は拒否 | 既定パスへの暗黙書込・上書きオプションを追加しない |
| D3 | コマンド | help / write / read / quit。行全体の完全一致、引数なし | 番号入力や名前の解析はまだ増やさずblock 15へ固定 |
| D4 | 入力 | 最大127 byte＋NUL。CR無視・LF確定。超過/NULはLFまで消費後に拒否。途中EOFは既存停止 | K2の入力境界に合わせ、切り詰めたコマンドを実行しない |
| D5 | 通知 | 下記の全文を使う。readのI/O失敗と内容不一致を区別 | read失敗を内容不一致として報告せず、照合をVM上で追える |
| D6 | 配置 | コード/定数末尾<=0x4000、転送0x5000〜0x51FF、入力0x5200〜0x527F、入力フラグ0x5280/0x5281 | L1専用配置。L3の名前領域とは別サンプルであり同時使用しない |
| D7 | VM部品 | read_line / compare_command / fill_pattern / verify_patternはleaf。最大CALLI1段/4 byte | 入力/比較/パターン処理を別々に小さく確認できる |
| D8 | host部品 | read_block/write_blockの型とI/O境界は下記。C標準I/O置換で故障注入 | VM本体にFS処理を足さず、実I/Oと失敗経路を同じ部品で検査 |
| D9 | 検証・生成物 | 下記ケース群と保持規約、再アセンブル全byte一致を検査。命令数/サイズ/ケース件数は実装後に測定 | 検証内容を先に定義し、件数・サイズは実測で記録する |

### 読者が使う操作（操作例）

以下はリポジトリ直下で行う。実装の検証結果は末尾に記録する。

```sh
make
./tools/create-disk-image disk.img
./handmade-vm programs/block-demo.bin
```

作成成功時のstdoutは次の1行（末尾LF）。成功時stderrは空、終了コード0。

```text
Created disk image: disk.img (8192 bytes)
```

一般の出力パスでは成功行のdisk.img部分だけを指定パスへ置き換え、他の文言は変えない。
作成ツールはargcが2以外ならstderrへ `Usage: create-disk-image PATH` とLFを出し、終了コード1。
open/write/ferror/closeのいずれかが失敗した場合はstderrへ `Create failed.` とLFを出し、終了コード1。
失敗時stdoutは空。新規作成の途中失敗で残った部分ファイルは自動削除しない。
exclusiveな新規作成にはC11のfopen(path, "wbx")を使い、既存ファイルやsymlink先を上書きしない。

block-demoは起動時に `Block> ` を改行なしで表示し、起動メッセージは追加しない。
writeはパターンを転送領域へ作ってSYSCALL 15を呼び、成功時だけ次のwrite成功通知を出す。
quitで終了後、同じVM起動コマンドをもう一度実行し、readで保存内容を照合する。
readはSYSCALL 14で読み込んだ後に512 byte全体を検査し、成功通知を出す。
readの前に転送領域へ期待パターンを置いて照合済みとすることはない。

| 入力/条件 | stdout（各通知末尾LF。quit以外は通知後Block>へ戻る） |
|---|---|
| write成功 | Written: block 15, 512 bytes. |
| write失敗 | Write failed. |
| read成功・全byte一致 | Read verified: block 15, 512 bytes. |
| readのI/O失敗 | Read failed. |
| readは成功・1 byteでも不一致 | Read mismatch. |
| 未知コマンド/空行/引数/半角空白付き | Unknown command. |
| 全体127 byte超過またはNUL | Input rejected. |
| quit | Goodbye from block demo（続いて既存HALTのCPU halted.） |

helpは次の4行をそのまま出す（各末尾LF）。入力時に自動trimは行わず、CRだけを無視する。

```text
help: show commands
write: write pattern to block 15
read: verify pattern in block 15
quit: exit
```

read/write失敗や不一致でもループを続ける。help/quit/未知/拒否では媒体を開かない。
quit/EOFで自動保存はしない。途中EOFは既存SYSCALL 2の `input EOF` とLFで停止し、未確定行を実行しない。
通常VM/monitorの既存通知はVMの規約に従う。入力echoは端末側の機能で、パイプ実行のstdoutに加えない。

この手順では永続媒体disk.imgと画面通知だけを使う。hex dump、cmpや/tmpのファイルを読者が手作業で調べる必要はない。
媒体が既にある場合は作成ツールが拒否するので、既存の媒体を自動削除・初期化して実演を続けない。

### host部品の規約

notes/block-storage.hに以下のstatic inline関数を置き、戻りuint32_tは0/1とする。

```c
uint32_t read_block(uint8_t *memory, size_t size,
                    uint32_t address, uint32_t block);
uint32_t write_block(const uint8_t *memory, size_t size,
                     uint32_t address, uint32_t block);
```

memoryは少なくともsize byteを持つ有効なhost配列。NULL/配列サイズの偽装は呼出側の規約違反であり、部品で隔離しない。
sizeは任意のテスト用配列サイズも許すが、addressとblockは常に32bit値。範囲は前節の減算方式で検査する。
転送用一時配列512 byteは関数ローカルとし、グローバルcacheや静的な可変状態を持たない。
fopen、fseek、ftell、fread/fwrite、ferror、fcloseをテスト側で置換可能にする。
seek末尾→ftell==8192→指定位置へseek→全量転送→closeという順を守る。
readではshort read/ferror/seek/tell/closeのいずれかの失敗で全VMメモリを保持する。
writeは媒体検査前に転送元512 byteをコピーし、転送不足/ferror/close失敗は操作失敗。
open失敗ではcloseなし、open成功では途中失敗でもcloseをちょうど1回。
無効番号/アドレスではopenせず、媒体とメモリを保持する。write開始後の媒体保持は保証しない。

作成ツールもfopen/fwrite/ferror/fcloseの故障を注入して検査し、open成功後のclose1回と既存パスの保持を検証する。
作成ツールの検査は新規作成部品とCLI引数/通知を分け、ファイル生成結果8192 byte全量が0であることを独立期待値と比較する。

### VM部品・配置・スタックの規約

mainループから各leafを直接CALLIし、leaf同士のCALLIは行わない。
4部品ともR0〜R7とzero flagはscratch、PCはRETで復帰、SPはCALLI前へ戻す。

| 部品 | 入力/結果 | 変更できるメモリ |
|---|---|---|
| read_line | 入力をLFまで消費。入力bufferへNUL終端。超過/NULの各フラグを毎回初期化して設定 | 0x5200〜0x527Fと0x5280/0x5281だけ |
| compare_command | R1=入力の終端0文字列、R2=定数の終端0文字列。R0=完全一致1/不一致0 | なし |
| fill_pattern | 固定512 byteのパターンを作る。戻りR0=0 | 0x5000〜0x51FFだけ |
| verify_pattern | 転送領域512 byteを00〜FFの2反復と照合。R0=一致0/不一致1 | なし |

入力の途中NULは保存せず拒否フラグを立て、後続をLFまで消費する。入力超過時も同様に消費する。
拒否フラグがある行はcommand比較へ渡さず、Input rejected.として扱う。
SYSCALL 14/15は前節の全レジスタ保持（R0以外）に従い、leafのscratch規約と混同しない。
mainのread/writeはR0=0x5000、R1=15。readの失敗時にはverify_patternを呼ばない。

最大CALLIは1段/4 byteなので、実行中の最小SPは0xFFFFC。通常quit後は0x100000。
read_line中のEOFでは既存停止規約により0xFFFFCのまま停止する。
命令/定数とbuffer/フラグ/stackの非重複を直接照合する。L1で0x4000〜0x47FFを作業領域として使わない。

### 検証内訳

- host部品: block 0/15/16/UINT32_MAX、512 byte範囲の先頭/最終有効/1 byte超過/末尾の次/UINT32_MAX、
  欠落/8191/8192/8193 byte媒体、全0/FF/00〜FF反復、各I/O故障とopen/close回数。
- VM経由: 同じhostベクトルに加え、R0結果とR1〜R7/SP/zero flag/running/is_child/fetch後PC、転送領域外の保持。
- guest部品: compareの一致/前方一致/空/大小文字、fillの全byte/境界目印、verifyの先頭/255/256/末尾破損と全メモリ保持、
  read_lineの0/1/126/127/128 byte・CRLF・NUL・EOF・拒否後の次コマンド。
- 統合I/O: stdout全文/空stderr/終了コード、help/write/read/quit/未知/拒否/失敗後続行、
  write→別プロセスでread、monitor停止後の復帰/再起動、媒体の指定block以外の全byte保持。
- 作成ツール: 引数個数0/1/2、新規/既存/不正パス、8192 byte全0、各I/O故障、既存内容とファイル集合の保持。

製品テストの正確なケース件数は実装したテスト定義から集計する。
binの命令数/サイズは実装後の実測とし、末尾<=0x4000と再アセンブル全byte一致を約束する。
読者向けの上記操作はローカル作業ディレクトリで実行し、通知全文と再起動後の照合成功を証拠として残す。
自動故障注入/境界テストは隔離環境を使えるが、その一時ファイルを読者向けの手動確認手順に転用しない。

## L共通の配置・生成物と検証の約束

新サンプルだけに適用し、旧binの配置・byteを変更しない。
L1〜L3は命令/定数末尾の次<=0x4000。L4は2026-12-11の規約改訂により末尾の次<=0x5000とし、editor作業域0x5000以降を据え置き、新editor専用FS作業域を0x6000〜0x67FFへ移す。コード/定数と作業域を分離する。2026-12-11に配置移動と部品・1操作接続を検証した。両接続入りprobeは18,481 byteで、対話用main込みの生成物測定は未実施（[部分実績](053-disk-multiline-editor.md#editor-relocation-2026-12-11)）。
L4の個別アドレス割当て・予約範囲は[Day 53の配置規約](053-disk-multiline-editor.md#d2-layout)を参照する。
L2/L3のFSは0x4000〜0x41FF=header、0x4200〜0x43FF=directory、0x4400〜0x45FF=data、0x4600〜0x47FF=検査用コピー・名前・状態。
L4専用FSは0x6000〜0x61FF=header、0x6200〜0x63FF=directory、0x6400〜0x65FF=data、0x6600〜0x67FF=検査用コピー・名前・状態と予約。内訳と変更禁止域は053 D2に従う。L4の本文保護比較の退避payloadも0x6400〜0x65FFを使う。旧0x4400〜0x45FFはL4ではコード/定数の範囲に含まれるため書き込まない。
L1〜L3の呼出側転送領域は0x5000〜0x51FF。
呼出側の名前領域0x5200〜0x521Fは、名前を入力してファイル操作を行うL3用とする。
名前を扱わないL1は、0x5200〜0x527Fを入力buffer、0x5280/0x5281を入力フラグに使う。
L4の転送/名前/復号/仮行数も0x5000以降へ置き、FS作業領域と分離する。旧K2の配置は変更しない。
スタックは従来どおり下向き。最大CALLI段数とscratch領域の正確な境界は各カードで確定・実測する。
L1の命令数・binサイズ・テスト件数は末尾の実測結果を参照。L2〜L4は未測定で、既存数値を流用しない。
各binの再アセンブル全byte一致、媒体8192 byte、指定領域外の保持を検証する。

### 検証順序と主要ベクトル

1. 本カードのABI/host部品規約に従い、部品を小さく検査してからVMの14/15へ統合する。
   番号0/15/16/UINT32_MAX、先頭0/0xFFE00/0xFFE01/末尾の次/UINT32_MAX、
   任意byteと512 byte全量、欠落/8191/8192/8193 byte媒体、open/seek/tell/read/write/closeの故障を含める。
   無効入力のopenなし、open成功ごとのclose1回、read失敗時全メモリ保持、レジスタ/状態/PCも直接比較する。
2. block-demoのwriteと別起動read、通常起動/monitor復帰、指定block以外の全byte保持を確認する。
   作成ツールの新規成功・既存拒否・失敗検出も検査する。媒体に書いた内容は独立した期待byte列で照合する。
3. L2はVM上の形式検査・名前比較・一覧・formatを部品確認後に統合する。
   header各field/予約、状態0/1/2、名前0/1/31/32 byte・終端/文字種/末尾padding、
   長さ0/1/511/512/513、重複名、大文字小文字、全0/切れた媒体、各format書込失敗を含める。
4. L3はVM命令のput/get/removeを抽出して実行し、C/PythonのFS実装のテストで代用しない。
   空き0/1/8、満杯新規拒否/上書き、最小空き再利用、空ファイル、容量不足、NUL/CR/LF含む任意byte、
   padding不正、各read/write段階の故障、本文/出力実長保持と失敗後cache不使用を検査する。
5. L4は行変換→FS部品との統合→新editorの順に確認し、K2で有効だった編集/入力/行形式の期待値を継承する。
   旧host保存先の期待は仮想ディスクへ置換する新サンプルの仕様として申告し、旧テスト自体は保持する。
   再起動後load、失敗後本文保持、最大512 byte、非自動format、quit/EOF非保存を確認する。
6. 各段階で全stdout/stderr/終了コード、VM状態、媒体全byte、再アセンブル一致、別ビルドVM/assembler、通常入口を確認する。
   回帰最低ラインはDay 49の既存セット・自己テスト・cmp・047-smokeに、その時点で完成したL段階のテストを加える。
   記録の所在はHANDOFFのDay 49完了節とwp/codex-049-evidence.json（回帰log-10、自己テスト11、cmp12、smoke13）。
   Lのケース数は実装後に実物から集計する。仕様案のみの段階でテスト成功や新生成物を報告しない。

## 記事への対応

記事の目的・実演・対象外は`articles/ROADMAP.md` のL記事配分節に置く。
本カードは各段階の実装・検証条件を定める。読者が試せる操作はローカルの作業ディレクトリで完結させる。
実装の現在地は[技術ROADMAP](../../ROADMAP.md#current-status)、再開手順は[HANDOFF](../HANDOFF.md)を参照する。

## 実装・検証結果（2026-12-02）

notes/block-storage.hを部品確認後、notes/vm.cのSYSCALL 14/15へ統合した。
host102・VM100・作成部品6ケースが通過。hostの小配列2件と作成部品6件はVM入口の件数に含めない。
2026-12-02、00〜FF反復のread/writeをhost・VMに各2件追加し、host100→102、VM98→100となった。
block-demoの実ASM部品38件を先行確認し、その全文を保持してサンプルへ統合した。
入出力/作成CLI73件が通過し、通常VMと状態計測ハーネス、別ビルドでも確認した。
検証ケースの重複実行を件数へ加算しない。

| 生成物 | 命令数 | 命令byte | 文字列数 | 文字列byte | 合計byte | 末尾の次 |
|---|---:|---:|---:|---:|---:|---|
| block-demo.bin | 150 | 600 | 14 | 300 | 900 | 0x384<=0x4000 |

通常/別ビルドassemblerの全byte一致、別ビルドVM、Makefileの通常入口、monitor復帰/再起動を確認した。
リポジトリ直下で媒体を新規作成し、別プロセスのwriteとreadで復元通知を確認。
disk.imgは8192 byte、block 0〜14保持、block 15は00〜FFの2反復と全byte一致した。
既存回帰セット、自己テスト、既存cmp、Day 47/49の独立ビルド・通常入口も通過。
初回hostテストはmacOSのmkdtemp宣言条件不足でコンパイル失敗し、テスト側へ_DARWIN_C_SOURCEを追加して再実行した。
詳しい検証範囲は[解説](../test-code-explanations/050-block-storage.md)、操作は[programs/README](../../programs/README.md#day-50-仮想ディスクのブロック入出力)を参照する。
