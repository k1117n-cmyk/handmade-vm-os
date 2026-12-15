# Day 53関連: 復旧hostサービス

## 状態・目的・基準

2026-12-10時点の対応対象はmacOSとする。Linux対応と独立ビルド・実I/O検証は保留とし、macOSでの本段階の完了条件には含めない。Linux向けAPI規約と既存の資料照合結果は保持するが、Linux対応済みとはしない。Linux検証を再開する場合はC5/C6に従い、macOSの結果を流用せず確認する。

2026-12-04、H1の正式名・番号、H2の入力・出力契約、H3の状態とID所有の契約、H4の故障・公開・削除の応答を規約とする。H5は全体の確認計画で、記録基本部品の部分実績は下記に示す。H6の部品境界・資源確保は規約とする。C1の公開関数・所有権は規約とし、C2の内部構造・処理境界は規約とし、C3の共通helperは規約とし、C4の故障対応表は規約とし、C5のhost別API対応は規約とし、C6の故障注入方式は規約、固定ケース・台帳/照合は全体の確認計画とし、記録基本部品の実績を下記に分ける。2026-12-05、C5のAPI選択とclose(EINTR)後の資源解放の根拠を照合した（[結果](#c5-evidence-2026-12-05)。macOSは資料と動作、Linuxは資料のみ）。2026-12-05に記録基本部品を実装・検証した（下記の実装範囲）。2026-12-06に媒体操作とC1公開dispatchまで実装・部品検証した（[範囲](#media-stage4)）。2026-12-10にC1ブロック入口・VM接続を実装し、macOSで検証した（[範囲](#vm-stage5)）。Linuxでのビルド・実I/Oは未実施。[復旧規約T1〜T6と確認計画T7](053-disk-editor-recovery.md#host-detail-proposal)を基準とする正式カードであり、以下に操作別契約・内部構造・故障注入方式と確認計画を示す。host別確認・VM入口の実績と台帳は[VM接続の実装範囲](#vm-stage5)に分ける。

本カードの表は実行済みのテスト件数を示さない。メモリ1 MiB、R0〜R7、既存ISAは[機械状態](000-machine-state.md)、通常の14/15は[050](050-block-storage.md)、記録形式・名前・保持数・復元条件は復旧規約P/Q節を基準とする。hostは記録のメタデータを検査するが、媒体内のFS形式・名前検索・LF形式を解釈しない。

<a id="record-core-stage3"></a>

## 記録基本部品の実装範囲（2026-12-05時点）

この節は記録部品だけを作った時点の実績を示す。2026-12-06の媒体部品と公開dispatchの追加は[媒体部品の実装範囲](#media-stage4)を参照する。

notes/recovery-host.hに、管理1 CREATE_ID、2 PUT_BODY、3 META、4 GET_BODY、5 LIST_NEXT、8 RELEASE、15 DETAILの記録基本処理を実装した。要求の事前検査と状態/所有判定は15操作すべての規約を対象とする。実媒体の読込み/置換・view操作・INSPECT・削除は未実装で、VMにも接続していない。

C1のinit/dispose/child_blockedの3関数は実装済み。C1のdispatch/read_block/write_blockは未実装であり、下記の公開6入口の規約は保持する。内部のrh_dispatch_recordsは、今回の7操作と不正操作番号の検査だけを扱い、後続の有効操作はhandled=falseで呼出側へ返す。このboolは内部ルーティング情報であり、未実装操作にguest ABIの結果値を作らない。未実装操作を含むABI検査と15×7状態表の検証は、rh_prepare_call/rh_state_resultへ直接行う。

C2の制御領域・呼出し領域、C3のscan_ids/create_id_record/read_record/publish_record/record_dispose/release_mediaを使用する。記録形式は3種を検査し、本文の公開・取得とMETA/LISTの状態を検証した。before/afterの公開・実媒体読込み/置換・削除handlerの統合は後続に残る。

検証はnotes/053-recovery-host-test.c、notes/053-recovery-record-faults.h、tools/test-recovery-host.pyによる396個の専用プロセスケースと458回のdriver呼出し。内訳は記録ルート301回（事前拒否/未実装ルート判定を含む）、要求検査46回、状態判定110回（15×7＋所有ID違反5）、初期化/破棄1回。うち故障を指定したケースは53個。独立したヘッダ/CRC/全byte期待値で、範囲・不要field・文字列・所有・保持上限・32回衝突・CRCを更新した不正field・部分write・公開前/後・必要なclose・応答と資源保持を検証した。台帳はbuild/recovery-record-cases.jsonへ生成する。

通常のOS境界での検証はnotes/053-recovery-record-native-test.cとtools/test-recovery-record-native.pyの2ケース。実host乱数からIDを作り、本文公開/取得/RELEASEと既存ID・disk.imgの保持を確認する。検証用の失敗設定は製品に組み込まない。ここまでのmacOS記録操作の確認と、未実施のLinux/媒体操作/VM入口の確認を区別する。H5/C4/C6全体の検証完了ではない。

<a id="media-open-questions"></a>

## 媒体処理の規約改訂（2026-12-06）

ID別生一時媒体の名前・後始末・通知/削除、DELETE_CHECKの104=0、COMMITの二段階種別検査と結果5/6の状態を、H2/H3/H4/C3/C4/C6と[復旧カードP4/P5/T3/T4/T6](053-disk-editor-recovery.md)の規約とする。after公開前の種別拒否6は段階8でview保持、公開後の結果5/6は結果/段階と資源を保持してFAILED、未変更確定の結果7/段階9では作成者の生一時媒体を後始末し、結果8では自動削除しない。

2026-12-06、媒体部品を改訂規約へ合わせ、ID別生一時媒体の後始末・照会/削除、DELETE_CHECK 104=0、COMMIT公開前後の状態を部品検証した。C3のrh_replace_diskもID引数を持つ宣言に適合している。VM接続・Linux・editor全体の確認とは区別する。

<a id="media-stage4"></a>

## 媒体部品の実装範囲（2026-12-06）

notes/recovery-host.hにBEGIN_SAVE、COMMIT_SAVE、OPEN_BEFORE、BEGIN_RESTORE、COMMIT_RESTORE、INSPECT、DELETE_CHECK、DELETEを追加し、C1のrecovery_host_dispatchで管理15操作を処理する。C3のread_disk/replace_disk/delete_knownも実装した。rh_dispatch_recordsは記録基本部品を単独検証する既存の内部入口として保持し、媒体操作を処理する入口とは区別する。

保存viewは保存前媒体と編集用コピーを別々に所有し、復元viewは検査済みbeforeを所有する。COMMITはafter公開前の種別検査後、after.recの再読込み・全byte一致を確認し、所有IDの生一時媒体.vm-disk-<id>.tmpを排他的に作成する。全長・内容・同期・closeと置換直前の種別再検査後にdisk.imgへrenameし、親同期と全byte照合を行う。置換前失敗と未変更を確定した結果7では自分が作成した一時媒体だけを後始末し、主結果/段階を保持する。結果8では残置を自動削除しない。META/LIST_NEXTのbit1で残置を通知し、DELETE_CHECKは104=0、DELETEは同IDの生一時媒体も対象とする。after公開前の種別拒否6はviewを保持し、公開後の再検査5/種別拒否6はFAILEDにする。RELEASEとdisposeは媒体の置換・記録削除を開始しない。

媒体部品は516プロセスケース・1,250回のdriver呼出しで検証した。before/afterのヘッダ・CRC・全長、媒体欠落/サイズ不正、公開/置換の前後、各COMMITのopen/close位置、BEGINのclose位置、短い転送、結果照合、部分削除と再試行、複数故障、UNCERTAIN後の参照失敗とRELEASEを含む。媒体更新のdriverモードはhostの編集用コピーを既知byte列へ変更する試験操作であり、SYSCALL 14/15やVM側FSの接続を検証した意味ではない。

故障差替えを使わない通常のOS境界では、媒体helper等の30プロセスケース・45呼出しと、実host乱数によるIDで保存→復元する2ケースを確認した。期待ヘッダ/CRCはPythonで独立に作り、媒体・記録・対象外ID・hostファイル・guestメモリを全byte照合する。試験用fdは各呼出しの復帰時0、終了時の確保残り0、open/close回数一致を確認する。[手順](../../programs/README.md#recovery-media-parts)と[解説](../test-code-explanations/053-recovery-media.md)を参照する。

この2026-12-06の媒体部品検証にはVM接続・終了/親子経路は含まない。2026-12-10のVM接続は[別の実装範囲](#vm-stage5)を参照する。Linuxと新editorは未確認。H5/C4/C6とD6/D7の全体検証完了ではない。

<a id="vm-stage5"></a>

## ブロック入口・VM接続の実装範囲（2026-12-10）

C1の全6入口を実装し、VMごとにRecoveryHostを埋め込む。SYSCALL 16は管理dispatchへ接続する。14/15はPLAINで既存のdisk.img、SAVE_VIEWで編集用コピー、BEFORE_VIEW/RESTORE_READYで復元元の読取りへ接続する。選択中の範囲/状態違反は戻り1・段階5/6でFAILEDとし、既存UNCERTAINは保持する。guest転送先・コピー・所有IDを保持し、DETAIL/RELEASEで確認・解放できる。

未終了ID/viewを持つ親の6/8/11を拒否し、子は独立PLAINから開始する。runの全終了経路でdisposeし、ロード失敗・子の解放でもdisposeする。initは未使用領域だけに使い、再初期化はdispose後に行う。媒体置換・記録削除を終了処理へ追加しない。

記録396ケース/458呼出しと媒体516ケース/1,250呼出しの既存ベクトルをVMモードでも照合した。要求検査46・状態判定110・再初期化1呼出し、媒体helper直呼びと試験モードはVM命令による管理サービスとは区別する。媒体更新モードはVMの15で全16 blockを書き込む。追加のブロック部品98ケース、VM状態/終了/親子188ケース、通常OS境界188ケース、通常VM直接/monitor 9ケースを検証した。[手順](../../programs/README.md#recovery-vm-parts)と[解説](../test-code-explanations/053-recovery-vm.md)を参照する。

macOSの独立ソースビルドでも同じhost/VM入口群と自己テストが通過した。Linuxの独立ビルド・実I/O、editor本体・共有FSとの経路接続・全体生成物の検証は未実施。H5/C4/C6・D6/D7の全体完了とは区別する。

## H1: 正式名・番号

正式保存先は `manual/specs/053-recovery-host-services.md`、題名は「Day 53関連: 復旧hostサービス」とする。既存のDay 53・段階L4を補助するカードとして扱い、新しいDay番号や記事番号を増やさない。カード番号53、syscall番号16、管理操作番号1〜15は異なる番号体系である。

L4内の保存・復旧を支えるhost契約を独立して参照できるよう、053の補助カードとして分ける。本カードを正本とし、仮カード `recovery-host-services-proposal.md` は併存させない。

## H2: 入力field・出力の操作別契約（規約）

R0=操作番号、R1=要求128 byte、戻りR0=結果0〜8、要求のoffsetとBE表現、R1〜R7/SP/flag保持はT3をそのまま使う。以下の記号を定義する。

- `I`: offset 16のID 17 byte。小文字16進16桁と終端0。ASCIIの `0000000000000000` も値0のIDとして扱い、17個の0 byteという未指定状態とは区別する。
- `N`: offset 33の名前32 byte。1〜31 byteと終端0、文法は046と同じ。終端後も0で埋める。これは新要求領域の具体化であり、旧名前付きsyscallの入力契約を変えない。
- `A/L`: offset 8/12の本文アドレスと実長または容量。`C`: offset 68の一覧index。
- ABI版offset 0は常に1、flagsと予約field、使わない入力fieldは0。応答32 byteの入力値は無視する。出力用のI/Nも入力時は全0とする。

| 操作 | 必要な入力 | 操作固有の出力 |
|---|---|---|
| 1 CREATE_ID | なし | 新I |
| 2 PUT_BODY | I/N/A/L、L=0〜512 | 本文記録公開の成否 |
| 3 META | I | N、3記録の状態、補助情報 |
| 4 GET_BODY | I/A/L、L=容量0〜512 | N、実長、本文payload |
| 5 LIST_NEXT | C=0〜64 | I/N、総ID数、記録状態、次index、補助情報 |
| 6 BEGIN_SAVE | I（所有する新ID） | view開始の成否 |
| 7 COMMIT_SAVE | I（同じ新ID） | 保存の成否/確定不明 |
| 8 RELEASE | なし | view/処理権解放の成否 |
| 9 OPEN_BEFORE | I（復元元） | 読取りview開始の成否 |
| 10 BEGIN_RESTORE | I（所有する復元先の新ID） | 現媒体退避/復元準備の成否 |
| 11 COMMIT_RESTORE | I（同じ新ID） | 媒体復元の成否/確定不明 |
| 12 INSPECT | I | 正常な媒体記録の状態と現媒体の照合結果 |
| 13 DELETE_CHECK | I | 削除対象の記録状態100。応答104=0。削除は行わない |
| 14 DELETE | I | 削除の成否/部分削除/確定不明 |
| 15 DETAIL | なし | 現在状態、最終失敗分類と段階 |

名前は先頭ASCII英数字、以後はASCII英数字と`.`/`_`/`-`、長さ1〜31 byteとする既存規約に従う。任意のhostパスを要求から受け取らない。C>64は引数不正1、Cが実際の件数以上で64以下なら一覧末尾2とする。

検査順を、要求全体の範囲→版/操作番号/予約/不要field/文字列→転送範囲と重なり→状態とID所有→host対象と記録、とする。前半の引数検査に失敗すれば結果1、ファイルI/Oと全VMメモリ変更なし。要求の最終有効先頭は0xFFF80、本文512 byteの最終有効先頭は0xFFE00。長さ0ではアドレス=0x100000を許し、byteを参照しない。全て減算で範囲を先に確認する。

GET_BODYの容量が正常な記録の実長より小さい場合は、記録を読んだ後の操作失敗として結果1を返し、転送先を保持する。容量0は空本文だけを読める。ここでは応答32 byteを返す。T3の「引数検査失敗でI/O/VMメモリ変更なし」は上記の事前検査を指す。結果1は事前検査失敗と記録依存の容量不足の両方に使い、容量不足用の追加結果値は設けない。

引数検査後は、応答32 byteを0で初期化して有効な出力だけを返す。112/116の最終失敗情報は有効だが、96/100/104/108は下記の条件に従う。エラーで0が返ったfieldを、欠落/正常などの意味に勝手に解釈しない。

- GET_BODYのpayload/N/実長は結果0のときだけ有効。失敗時は転送先を保持する。
- CREATE_IDのIは結果0、または結果8でもID確保済みの場合に有効。確保できなかった場合は全0のまま。LIST_NEXTのI/Nは結果0だけ有効、末尾2では全0とする。
- LIST_NEXTの総数と次indexは、正常な列挙の結果0/2で有効。末尾では次index=総数。0/2で状態更新やファイル作成を行わない。
- META/LIST_NEXT/INSPECT/DELETE_CHECKの記録状態100は結果0だけ有効。代表名はT2に従い、検査できた正常記録がなければ全0として「不明」を表示する。
- META/LIST_NEXTの104 bit1はID内の一時記録と、同IDの生一時媒体`.vm-disk-<id>.tmp`の残置を含む。生一時媒体の有無は記録状態100を変更しない。
- DELETE_CHECKはID内既知6項目と同IDの生一時媒体1個の対象種別/削除可否を検査するが削除せず、事前引数検査を通過して応答を返す全結果で104=0とする。補助bitはMETA/LIST_NEXTで取得する。事前引数不正で全VMメモリを保持する契約は変えない。
- DELETEの結果7/8では部分削除の補助bitを有効とするが、記録状態100を完全な一覧と解釈しない。残る状態はMETA/LIST_NEXTで再取得する。
- DETAILは結果0で104/112/116が有効。他の操作固有出力を持たない操作は96/100/104/108を0とし、意味のある状態は参照操作で取得する。

INSPECTは少なくとも1つ正常なbefore/after記録を必要とする。ID自体がなければ2、IDはあるが照合可能な媒体記録がなければT3の規則に従い5、必要なread失敗なら7とする。片方が欠落/形式不正でも他方が正常ならそのpayloadを照合できる。現媒体欠落/サイズ不正は成功した照会結果として補助4/5で区別する。現在の一致を過去の保存成否へ読み替えない。

## H3: 状態とID所有の操作別契約（規約）

P=PLAIN、R=RECORDING、S=SAVE_VIEW、B=BEFORE_VIEW、V=RESTORE_READY、F=FAILED、U=UNCERTAIN。○は下記の条件を検査して許可、—は結果4で拒否する。引数不正1の検査はこの表より先とする。

| 操作 | P | R | S | B | V | F | U |
|---|---|---|---|---|---|---|---|
| CREATE_ID | ○ | — | — | ○ | — | — | — |
| PUT_BODY | — | ○ | — | — | — | — | — |
| META | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| GET_BODY | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| LIST_NEXT | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| BEGIN_SAVE | — | ○ | — | — | — | — | — |
| COMMIT_SAVE | — | — | ○ | — | — | — | — |
| RELEASE | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| OPEN_BEFORE | ○ | — | — | — | — | — | — |
| BEGIN_RESTORE | — | — | — | ○ | — | — | — |
| COMMIT_RESTORE | — | — | — | — | ○ | — | — |
| INSPECT | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| DELETE_CHECK | ○ | ○ | ○ | ○ | ○ | ○ | ○ |
| DELETE | ○ | — | — | — | — | — | — |
| DETAIL | ○ | ○ | ○ | ○ | ○ | ○ | ○ |

- CREATE_IDは未終了の新IDを持っていないことを要求する。Bでは読取りviewを保持したまま復元先の新IDを確保し、状態Bを維持する。Pからの確保はRへ移る。
- PUT_BODYは所有する新IDだけへ1度公開する。既存完成名の再上書きは拒否する。成功してもRを保ち、本文退避ならRELEASE、通常saveならBEGIN_SAVEへ進む。
- BEGIN_SAVEは所有新IDと正常なbody.recを要求する。BEGIN_RESTOREは所有新IDと検査済み復元元viewを要求する。FS検査とfs_putの成功はVM側の呼出契約とし、hostはFS構造を検査しない。
- COMMITは同種view/同じ所有IDでのみ許可し、成功でP、処理中のI/O等失敗でF、公開/置換結果が確定できなければUとする。引数/上限/状態等の事前拒否は既存view/所有IDを保持する。2026-12-06改訂ではdisk.imgをafter公開前と置換直前に種別検査する。公開前の結果6/段階8はafter/生一時媒体を作らずS/VとID/資源を保持し、対象是正後の明示COMMITを許す。公開後の再検査/全byte不一致5/段階7、置換直前の種別拒否6/段階8は結果/段階とID/view/記録/実媒体を保持してFへ移す。既存UはFへ変更しない。F/Uでは再COMMITは状態違反4、RELEASE後の保存/復元は新IDで始め、完成afterを再利用しない。
- DELETE_CHECKは参照操作だが、対象が進行中の新ID/復元元IDなら4。DELETEは他IDに対してもPだけで許すものとし、処理中に別IDの記録削除を挟まない。対象はP4のID内既知6項目と同IDの生一時媒体1個だけとし、ID内走査上限6と他ID/無関係なhostファイルの保持を維持する。
- RELEASEは所有権と大きいコピー資源を解放してPへ戻す。記録を消さず、最終失敗情報を保持する小さい制御領域はVM終了まで保持する。各サービスのfile/dirfdは復帰までに後始末し、RELEASE/disposeで媒体書込み・記録削除や残存生一時媒体の削除を開始しない。

一覧末尾2は通常の列挙終了なので最終失敗情報を更新しない。DETAIL/参照操作/RELEASEの成功で直前の失敗を消さない。新しい変更操作の成功では最終失敗を0へ戻すものとし、各コマンドの結果はその操作の戻りR0を基準にする。以前の記録の成否履歴を再構成しない。

## H4: 故障・公開・削除の応答（規約）

T6の公開/置換順と保証境界を基準とする。短いread/writeを検出したら失敗とし、その場で追記や処理全体の自動再試行を行わない。partial writeした一時記録を完成名へ公開しない。

| 段階 | 操作例 | 結果と保持するもの |
|---|---|---|
| 引数/状態/保持数の事前検査 | 全操作 | 1/4/3。ファイル更新なし、既存view保持 |
| host機能/対象種別の事前検査 | 全操作 | 変更を始める前に非対応を識別したら6。COMMITのafter公開前の種別準備検査は段階8でS/VとID/view保持 |
| ID確保と親同期 | CREATE_ID | 確保前失敗は7。mkdir後の同期不確定は8、確保済みIを返す |
| 本文の一時記録 | PUT_BODY | 公開前read/write/close/同期失敗は7、実媒体と既存記録を保持 |
| 保存前媒体/作業コピー確保 | BEGIN_SAVE/BEGIN_RESTORE | 長さ不正5、I/O/資源失敗7。Q5の現媒体欠落だけは許す |
| コピーI/O | 14/15の選択中 | 戻り0/1を維持。失敗はFへ移し、DETAILに5/6段階を残す |
| 更新後記録/生の一時媒体 | COMMIT_SAVE/RESTORE | 公開前I/O失敗7、実媒体未置換。after公開後の再検査/不一致5は段階7、種別再検査6は段階8でF、資源/記録を保持 |
| linkat/renameatの公開・置換 | 記録公開/COMMIT | 呼出しを試みた後、未変更を確定できなければ8として扱う |
| 公開先のディレクトリ同期/結果照合 | 公開/COMMIT | 失敗は8。記録とbefore/afterを保持し、成功へ読み替えない |
| 同期済み完成記録の一時名除去 | 各公開操作 | 完成記録を不正扱いにしない。後片付け残りはMETAで確認 |
| ID内既知記録と同ID生一時媒体の削除 | DELETE | 一部除去後の失敗7、補助bit0。IDディレクトリが残れば保持数に含める |
| ID除去後の親同期 | DELETE | 永続化を確定できなければ8。部分削除情報とともに再確認を案内 |

公開/置換の試行で非変更を確認できない場合も8に含めるのは、T3/T6の「確定不明」を操作別に具体化する規約である。特定hostのエラー戻りだけで「絶対に変更されていない」と推測しない。各hostで確認できたAPI契約と故障注入の条件を実装前に対応表へ記す。

2026-12-06改訂の生一時媒体は`.vm-disk-<id>.tmp`で、COMMITの所有新IDを使う。置換試行前の失敗、またはC5で未変更を確定できた置換結果7では、その呼出し自身が排他的作成した生一時媒体だけをclose後にunlinkし、作業ディレクトリを同期する。後者は主結果7/段階9を保持する。作成できなかった既存項目を消さず、後始末失敗で主結果/段階を成功や別分類へ変更しない。結果8では残る生一時媒体を自動削除せず、before/afterとともに保持する。再起動後も残置をMETA/LIST_NEXTのbit1で通知し、DELETEへ接続する。生一時媒体とID内既知項目を除去して作業ディレクトリの必要な同期を確認するまでIDを残し、ID除去後に親.vm-recoveryを同期する。

META/LIST_NEXTの部分削除bitは、同じVM内で把握したIDの部分削除を示す。再起動後は不完全なファイル集合から原因を推測せず、存在する記録と一時名の状態を示す。必要な既知情報はhost制御領域に保持し、完全削除または新規ID確保時に古い対応を除く。

T3の後片付け補助bitは参照操作で取得する。公開操作の結果0だけでなく失敗7/8の後も、先に主結果を保持してからMETAで残る一時記録/ID別生一時媒体を照会する。META自体が失敗した場合は公開/保存の成功と後片付け状態の未確認を分けて通知し、確定済みの保存を失敗へ変更しない。結果7/8の保存後にMETAが0でも、保存を成功へ変更しない。

## H5: 操作別の確認計画

| 群 | 確認内容と期待の基準 |
|---|---|
| A: 要求領域 | 0xFFF80/0xFFF81、UINT32_MAX、版/予約/不要field。不正時は全VMメモリ保持、正常時はT3出力範囲だけを更新。R1〜R7/SP/flag保持 |
| B: 本文/文字列 | 長さ0/512/513、0xFFE00/0xFFE01、要求との重なり、ID/名前の長さ・文字種・終端/末尾0。容量0での空本文成功と非空本文の容量不足を区別 |
| C: 操作/状態 | 15操作×7状態と、Bで新ID所有あり/なし、同一/別ID、重複公開、RELEASE後の通常14/15 |
| D: 一覧/メタデータ | 0/63/64 ID、末尾index64、ID候補32回衝突、走査128項目、ID内6ファイル/未知項目、代表名不一致 |
| E: 故障 | 各操作のopen/read/partial write/close/ファイル同期/link/rename/ディレクトリ同期/後片付け。結果/段階/出力有効条件を照合 |
| F: 復旧/終了 | 本文のみ記録、現媒体欠落/サイズ不正、Q5の別ID退避、確定不明の明示照合、部分削除と再試行、VM終了/再初期化/子の非共有 |

固定のbyte列と独立した期待値で、本文/行数、対象外ID、置換前の実媒体、予約領域の全byte保持を確認する。ファイル集合・サイズ・CRC・close回数・資源解放も記録する。旧サンプル/通常14/15回帰、host別の独立ビルド、生成物一致/収容/SP測定をT7に沿って行う。15×7は表の組合せ数であり、テストの実行件数ではない。実際のケース名・内訳・件数は実装後の台帳とログで示す。

## H6: C部品の境界と資源確保（規約）

部品を `notes/recovery-host.h` とし、VMのレジスタ処理から切り離す。dispatchはメモリ/サイズ/操作番号/要求アドレスを受け、0〜8を返す。ブロックread/write入口は0/1を返し、通常状態では既存block-storage部品へ渡す。guestへ表示を出さない。

最小の制御領域はVMのhost構造体へ置き、媒体コピー等の大きい資源を必要時に確保する。初回の引数不正や作業コピー確保失敗でも最終失敗情報を保持できるためである。T5のhost contextを制御領域と媒体資源に分け、制御領域をVMごとに保持し、大きい資源だけを必要時に確保する。VMのguestメモリへ追加の大きな領域は割り当てない。

H1の正式名・番号、H2の入力・出力契約、H3の状態とID所有の契約、H4の故障・公開・削除の応答は規約とし、H5は確認計画、H6の部品境界・資源確保は規約として区別する。H5の記録・媒体部品の検証は上記の実装範囲を参照し、VM入口の部分実績は[VM接続の実装範囲](#vm-stage5)に分ける。通知/解析/照合UIと復旧経路はeditor D4-A/B・D5の規約、検証/生成物条件はD6/D7の未実行の確認計画に従う。C関数型・所有権・内部構造・故障応答/注入はC1〜C6に従う。host別APIの根拠は2026-12-05に照合した（[C5の結果](#c5-evidence-2026-12-05)。macOSは資料と動作、Linuxは資料のみ）。Linuxでのビルド・実I/Oは未実施。VM入口の台帳・検証は[VM接続の実装範囲](#vm-stage5)を参照する。媒体部品の台帳は[実装範囲](#media-stage4)を参照する。記録部品の部分実装・検証と全体の完了を区別する。

## C1: 公開関数と所有権（規約）

2026-12-04、H6の部品境界を、VM初期化・子VM解放とblock-storage部品へ接続する公開関数として規約化する。以下は全6入口の宣言規約。2026-12-06時点の実装はinit/dispose/child_blocked/dispatchまでで、read_block/write_blockは未実装のため、この時点の部分実装を全入口の使用例としては扱わない。2026-12-10に全6入口を実装した（[範囲](#vm-stage5)）。`RecoveryHost` はVMごとに値として保持する制御型とし、埋込み可能な完全型を同ヘッダーに定義する。内部field・各操作の内部関数型はC2、共通helperはC3に従う。

6入口は`notes/recovery-host.h`内の`static inline`関数として定義する。C1の「公開」は呼出側が利用する入口という役割を表す。C3の内部helperを含めて関数は各翻訳単位の内部結合とし、VMごとの状態は`RecoveryHost`に保持する。

```c
static inline void recovery_host_init(RecoveryHost *host);
static inline void recovery_host_dispose(RecoveryHost *host);
static inline bool recovery_host_child_blocked(const RecoveryHost *host);
static inline uint32_t recovery_host_dispatch(RecoveryHost *host, uint8_t *memory,
                                              size_t size, uint32_t operation,
                                              uint32_t request_address);
static inline uint32_t recovery_host_read_block(RecoveryHost *host, uint8_t *memory,
                                                size_t size, uint32_t address,
                                                uint32_t block);
static inline uint32_t recovery_host_write_block(RecoveryHost *host,
                                                 const uint8_t *memory,
                                                 size_t size, uint32_t address,
                                                 uint32_t block);
```

- `init` は未使用の制御領域をPLAIN・資源なし・最終失敗なしへ初期化するだけとし、媒体/記録のI/Oや大きい資源確保を行わない。使用中の領域へ再度呼ばず、再初期化前に `dispose` を呼ぶ。
- `dispose` は初期化済み制御領域が所有するhost資源を解放し、再度呼んでも二重解放しない。媒体の置換・記録削除を開始しない。H3のRELEASEとは区別し、VM終了/再初期化時だけ失敗情報も破棄する。未初期化領域には呼ばない。
- VMは制御領域を所有し、制御領域は媒体コピー等を単独所有する。VM/制御領域を値コピーして資源を共有しない。子は独立して初期化し、親から制御領域を複製しない。
- `child_blocked` は未終了の所有新IDまたはviewを保持しているかを返す。状態名だけを根拠にせず、T4の子起動禁止条件を照合する。実際の子起動拒否とR0への返却はVM側が行う。
- `dispatch` は要求を同期処理し0〜8を返す。VMメモリはその呼出し中だけ借用し、ポインタを次の呼出しへ持ち越さない。VM側がR0を更新し、他レジスタ等をT3どおり保持する。
- ブロック入口は0/1を返す。PLAINでは既存の `read_block` / `write_block` へ渡し、選択中はT4の接続/拒否に従う。失敗時のguest転送先保持は既存契約と同じにする。
- file/dirfdはサービス復帰までに閉じ、close失敗をH4の結果へ反映する。媒体コピー等の呼出しをまたぐ資源は制御領域に属し、RELEASE/VM終了で解放する。画面への通知は行わない。

H6の埋込み制御領域に合わせ、上記の6入口でVMとの境界を定める。C1は公開関数・所有権を定める。内部field/内部関数はC2/C3、故障応答/注入とhost別APIはC4〜C6、editor通知/解析/経路はD4-A/B・D5の規約、検証/生成物条件はD6/D7の確認計画に従う。記録部品の台帳は実装範囲を参照。媒体部品の台帳は[実装範囲](#media-stage4)を参照。VM入口の台帳は[VM接続の実装範囲](#vm-stage5)、Linux確認は未実施。

## C2: 内部構造と処理境界（規約）

2026-12-04の規約。C1の公開6入口を保ち、内部構造と管理15操作の処理境界を次のように具体化する。以下はhost内部の設計規約であり、guest ABI・記録形式・VMメモリ配置を変更しない。具体的なC構造体のpaddingやsizeofは実装後に測定する。

### 制御領域と媒体資源

`RecoveryHost` の内部field群を次の構成とする。いずれもVMごとの状態で、globalな共有状態へ置かない。

| field群 | 保持内容・寿命 |
|---|---|
| 状態と失敗 | T3の状態番号、最終失敗分類/段階。RELEASE後も失敗情報を保持し、disposeで破棄 |
| 所有新ID | 有効flagとID 17 byte。最大1つ、COMMIT成功/RELEASE/disposeで処理権を解除 |
| 復元元ID | 有効flagとID 17 byte。復元元viewを保持中だけ有効。所有新IDと区別 |
| view種別 | なし/保存/復元元。FAILED/UNCERTAINでも解放する資源の種類を保持し、処理を再開しない |
| 処理対象名 | 名前32 byte。保存では正常body.rec、復元では正常before.recの名前を使用。他IDの参照結果で上書きしない |
| 媒体ポインタ | 下記の読取り元/編集用の2本。未確保はNULL、各領域は単独所有 |
| 部分削除台帳 | ID 17 byteを最大64件と件数。H4の同じVM内で把握した部分削除にだけ使用 |

- 保存viewでは、読取り元へ保存前の8,192 byteを保持し、編集用へ別の8,192 byteをコピーする。14/15は編集用だけへ接続し、保存前byte列を保持する。
- 復元元view/RESTORE_READYでは、読取り元へ検査済み復元元8,192 byteを保持し、編集用はNULLとする。14は読取り元へ接続し、15は拒否する。BEGIN_RESTOREで退避する現在媒体は別の一時領域へ読み、before.rec公開後に解放し、復元元を上書きしない。Q5の現媒体欠落時は現在媒体の退避だけ省略する。
- 一時領域は呼出し内で解放し、view用領域はCOMMIT成功/RELEASE/disposeで解放する。FAILED/UNCERTAINでは既存view資源とIDを保持してブロック操作を拒否し、明示RELEASEまたはdisposeで解放する。
- 部分削除台帳はDELETEが一部除去を把握した時に登録し、完全削除時に対応を除く。CREATE_IDでは専用場所の既存走査と照合し、不存在を確認できた古い対応だけを除く。確認できない場合は既定の結果分類に従い作成を開始しない。ID削除後の同期不確定では不在IDの対応も一時的に残り得るが、新規確保前に不存在を確認できた対応を除き、既存の保持上限64の範囲で管理する。新たな保持数制限は設けない。META/LIST_NEXTは台帳を参照するだけで更新せず、再起動後に不完全な集合から削除経緯を推測しない。

### 呼出し単位の処理領域と内部関数

`RecoveryCall` を1回のdispatchだけの処理領域とする。借用するVMメモリ/size/操作番号/要求アドレス、範囲確認後にコピーした要求128 byte、最大512 byteの本文作業領域、出力有効情報を保持する。要求のコピーを編集しても、事前検査に失敗した場合はguestへ書き戻さない。PUT_BODYの転送元コピーとGET_BODYの全検査/close後の一括反映をH2/T3どおりに行う。

管理操作の内部handlerは、操作名ごとの `rh_create_id` / `rh_put_body` / `rh_meta` / `rh_get_body` / `rh_list_next` / `rh_begin_save` / `rh_commit_save` / `rh_release` / `rh_open_before` / `rh_begin_restore` / `rh_commit_restore` / `rh_inspect` / `rh_delete_check` / `rh_delete` / `rh_detail` の15個に分ける。共通の関数型は次のとおりとする。

```c
static inline uint32_t rh_operation(RecoveryHost *host, RecoveryCall *call);
```

`rh_operation` は共通型を示す仮名であり、実際には上記の操作名を使う。handlerは0〜8を返し、VMレジスタやguestメモリへ直接結果を書き込まない。dispatchが範囲/入力検査→状態/所有検査→対象handler→H2の有効出力だけguestへ反映、の順を管理する。GET_BODYの本文だけを例外に直接転送せず、本文もdispatchが検査済み領域から一括反映する。

記録全検査、記録公開、実媒体置換、既知項目削除、失敗分類/状態遷移、資源解放は内部helperへ分け、各handlerから共用する。I/O用helperはguestメモリを受け取らず、host上のbyte列と検査済みID/固定名を受け取る。helperの個別関数型はC3、host別API対応はC5、故障注入点と期待応答はC4/C6に従う。editor通知/解析/経路はD4-A/B・D5の規約、検証/生成物条件はD6/D7の確認計画を参照する。記録・媒体部品の台帳は作成・実行済み、VM入口の実績は[VM接続の実装範囲](#vm-stage5)を参照する。

## C3: 共通helperの関数型と責務（規約）

2026-12-04の規約。C1の公開入口、C2の15操作handlerを保持し、host I/Oと後始末を以下の共通helperへ分ける。guestメモリ・VMレジスタをI/O用helperへ渡さず、検査済みIDと固定の記録種別だけで対象を指定する。hostの任意パスをguestから受け付けない。

### 内部の結果型と出力所有権

`RecoveryIoResult` は結果0〜8と、操作固有の事実を示すeffect情報を返す内部型とする。effectはID確保済み/完成名公開確認済み/同期確認済み/一時名後片付け残り/一部削除済み/ID除去確認済みを区別する。結果8で未確認のeffectをfalseとしても「未変更」の根拠にはしない。結果値を主とし、公開試行後に未変更を確定できなければH4どおり8を返す。

`RecoveryRecord` は検査済みの種別/ID/名前/実長とhost上payloadを持つ内部型とする。呼出し側は空で初期化した出力を渡し、正常読込み時だけpayloadの所有権を受け取る。失敗時は出力を空のままにし、helper内で確保した資源を解放する。`RecoveryIdList` は最大64 IDの辞書順一覧と件数を持ち、走査上限128/未知項目拒否をT2どおり適用する。これらのhost構造体を記録へ直接書き出さない。

### 関数宣言仕様

以下は内部型を使う宣言規約。2026-12-06改訂のreplace_diskはID引数を持つ。2026-12-06に媒体部品の実装・部品検証も本宣言へ合わせた。

```c
static inline RecoveryIoResult rh_scan_ids(RecoveryIdList *out);
static inline RecoveryIoResult rh_create_id_record(char out_id[17]);
static inline RecoveryIoResult rh_read_record(const char id[17],
                                              uint32_t kind,
                                              RecoveryRecord *out);
static inline RecoveryIoResult rh_publish_record(const char id[17],
                                                 uint32_t kind,
                                                 const char name[32],
                                                 const uint8_t *payload,
                                                 size_t length);
static inline RecoveryIoResult rh_read_disk(uint8_t out[8192],
                                            bool allow_missing,
                                            bool *missing);
static inline RecoveryIoResult rh_replace_disk(const char id[17],
                                               const uint8_t image[8192]);
static inline RecoveryIoResult rh_delete_known(const char id[17]);
static inline void rh_record_dispose(RecoveryRecord *record);
static inline void rh_release_media(RecoveryHost *host);
```

| helper | 責務・出力 |
|---|---|
| scan_ids | 読取りだけでID一覧を取得。正常時だけ一覧を返す。部分削除台帳を更新しない |
| create_id_record | 上限/走査を検査し、乱数候補最大32回と排他作成/親同期を実施。成功時、または確定不明でもID確保済みならIDを返す。C2の台帳同期はhandlerが先に行う |
| read_record | P2の全条件とcloseを検査後だけ正常記録を返す。欠落2/形式不正5/I/O失敗7等を分け、他種別の不正をGET_BODYへ波及させない |
| publish_record | 本文/媒体の規定長を検査し、一時記録の全書込み・同期・close→既存完成名を置換しない公開→親同期→一時名除去。公開前7/確定不明8/後片付け残りをH4どおり区別 |
| read_disk | 現媒体を正確に8,192 byte読みcloseした後だけoutへ反映。失敗時はout保持。allow_missingはQ5の現媒体退避だけでtrueとし、欠落時は結果0/missing=true/out保持。成功した実読込みではmissing=false。失敗時のmissingは無効 |
| replace_disk | 検査済みの所有新IDとimageを受ける。handlerがafter公開前の種別検査と正常after.rec/imageの全byte一致を確認後だけ呼ぶ。ID別生一時媒体の排他的作成/全長/内容/同期/close確認→置換直前の種別再検査→置換→親同期/照合。試行前失敗/未変更確定7では作成者の一時媒体を後始末し、主結果/段階を保持。8では自動削除しない。自動再試行・巻戻しなし |
| delete_known | P4の全対象事前検査後、ID内の既知完成/一時記録6項目と同IDの生一時媒体1個を除去し、作業ディレクトリの必要な同期を確認してからIDを除去、親.vm-recoveryを同期。生一時媒体の除去/同期が未確認ならIDを残す。途中失敗7とID除去後の同期/必要close不確定8を区別し、変更の事実をeffectへ返す |
| record_dispose | 初期化済みの空/正常記録を解放して空へ戻す。二度呼んでも二重解放しない。ファイル更新なし |
| release_media | C2の2媒体ポインタを解放しNULLへ戻す。ID/状態/失敗情報/台帳の更新はhandlerまたは公開disposeが担当する |

短いread/writeとclose失敗を成功にしない。file/dirfdは各I/O用helperが復帰までに閉じ、二度closeしない。全read検査・close後の出力反映のために必要な作業領域もhost側に置く。result/effectからH2応答とT4状態を確定するのはhandlerとし、I/O用helperがRecoveryHostの状態を直接更新する方式は採らない。

C3は共通helper契約の規約とする。故障注入点、失敗段階/出力有効性/状態遷移はC4/C6、host別API対応・未変更判定はC5に従う。editor通知/解析/照合UIと経路はD4-A/B・D5、検証/生成物条件はD6/D7を参照する。host別の根拠は2026-12-05に照合した（macOSは資料と動作、Linuxは資料のみ）。Linuxでのビルド・実I/Oは未実施。VM入口の実装・検証は[部分実績](#vm-stage5)を参照する。媒体部品は[実装範囲](#media-stage4)を参照。記録基本部品は上記の実装範囲を参照。

## C4: 故障注入・失敗段階・応答・状態の対応（規約）

2026-12-04の規約。H2/H3/H4とC1〜C3を基準に、操作ごとの失敗段階と注入条件を対応付ける。以下は実装前の期待条件で、実行済みのケース数ではない。host別APIの対応と未変更判定の根拠は別の対応表で具体化する。

### 段階番号と状態の規約

1. T3の段階5は一覧走査・記録参照・媒体照合も含む「読取り/照合」とする。他の段階番号と結果0〜8は保持する。GET_BODYの容量不足は結果1/段階1で、事前引数検査とは異なり応答32 byteを返す。
2. 既にUNCERTAINの場合、その後の参照操作のI/O失敗でもUNCERTAINを保持する。直近の失敗分類/段階は更新するが、以前の公開/置換の確定不明をFAILEDへ落として消さない。戻りR0は直近の操作の成否で、DETAILは状態と直近の失敗を分けて示す。T4の処理中の管理I/O失敗でFAILEDとする規則は、既存UNCERTAINには適用しない。

それ以外は、引数/状態/上限と処理開始前の対象・形式検査の拒否ではview/IDを保持し、処理中のI/O・資源失敗では所有新IDまたはviewがあればFAILED、なければPLAINを保持する。COMMITでafter公開前に種別非対応を検出した6/段階8はview/ID保持とし、after公開後の再検査/不一致5/段階7と置換直前の種別拒否6/段階8はFAILEDへ移す。既存UNCERTAINは保持する。結果8はUNCERTAINへ移し、確保済みID/viewを保持する。COMMIT成功とRELEASEはPLAINへ戻り、RELEASEでも失敗情報を保持する。既存FAILED/UNCERTAINの参照成功で状態を解除しない。

### 操作ごとの失敗段階

段階はT3の1=引数/2=ID確保/3=本文公開/4=保存前媒体確保/5=読取り・照合/6=view write/7=更新後媒体公開/8=生の一時媒体（after公開前の種別準備検査を含む）/9=実媒体置換/10=公開先ディレクトリ同期/11=削除を使う。各操作の事前引数不正は常に段階1、結果1で、guestの全メモリとhost媒体/記録を保持する。以下の出力はH2で有効とした範囲だけを返す。

| 操作 | 操作固有の段階 | 失敗・末尾時の出力/保持 |
|---|---|---|
| CREATE_ID | 走査/乱数/作成2、作成後の親同期10 | 確保前7ならID出力なし。確保後8ではIDを返し所有権を保持 |
| PUT_BODY | 事前の記録確認5、本文公開3、公開先同期10 | 実媒体保持。公開済み/途中の記録を自動消去しない |
| META | 5 | 参照自体の失敗では記録状態/名前を有効としない |
| GET_BODY | 記録読込み5、容量不足1 | 本文/名前/実長は成功時だけ有効。失敗時は転送先保持 |
| LIST_NEXT | 5 | 正常末尾2では総数/次indexだけ有効、ID/名前0。失敗情報を更新しない |
| BEGIN_SAVE | body事前確認5、媒体読込み/コピー/before公開4、公開先同期10 | 事前拒否で所有ID保持。処理中失敗でもbody/実媒体を保持 |
| COMMIT_SAVE | 公開前種別準備検査8、after公開/再検査7、生一時媒体/種別再検査8、置換/照合9、親同期10 | 公開前6はview保持。公開後5/6はFAILED。未変更確定7は作成者の生一時媒体を後始末。確定不明8は自動削除せず記録/view/ID保持 |
| RELEASE | I/Oなし | 結果0。資源解放後も記録/失敗情報保持 |
| OPEN_BEFORE | 5 | 全検査/close/コピー準備成功前にviewを切り替えない |
| BEGIN_RESTORE | 現媒体読込み/退避4、before公開先同期10 | 復元元保持。Q5の媒体欠落は退避だけ省略、サイズ不正5は拒否 |
| COMMIT_RESTORE | 公開前種別準備検査8、after公開/再検査7、生一時媒体/種別再検査8、置換/照合9、親同期10 | 保存と同じ5/6/7/8と状態/後始末分類。本文/行数を変更しない |
| INSPECT | 5 | 正常な照合だけ補助0〜5が有効。現在の一致で過去の保存結果を上書きしない |
| DELETE_CHECK | 11 | ID内既知項目/同ID生一時媒体の非対応種別/禁止条件を拒否。応答104=0。記録/実媒体を変更しない |
| DELETE | 検査/除去/ID除去前の同期11、ID除去後の親同期10 | 一部削除7/同期不確定8で補助bit0を有効。完全な記録状態は再照会 |
| DETAIL | I/Oなし | 結果0。状態/直近の失敗分類・段階を返す |

### 故障注入と期待条件

注入点は操作名/helper名/対象種別/段階/同一段階内の呼出し位置で識別する。1ケースにつき1点の故障から確認し、その後に主処理失敗とclose失敗等の組合せを確認する。対象の実データを破壊して故障を作らず、隔離した試験用媒体・記録とI/O境界の注入を使う。

| 注入・入力条件 | 結果と保持・出力 |
|---|---|
| 事前引数/範囲/重なり不正 | 1/段階1。I/Oなし、guest全メモリ保持 |
| 引数正常だが状態/所有ID/上限違反 | 4/3。応答32 byteを返すが既存view/IDと媒体/記録を保持 |
| 公開済み記録の形式/長さ/CRC不正 | 必要記録の取得は5。META/LIST_NEXTで不正状態を正常に取得できた場合は0、GET_BODYは他種別の不正に依存しない |
| 事前に確定した欠落/非対応 | 必要対象欠落2、非対応6。COMMITの公開前種別拒否6は段階8でview保持。Q5の媒体欠落とINSPECTの現媒体欠落は既存の成功照会規則を適用 |
| after公開後の再検査/不一致・種別再検査 | 5/段階7または6/段階8でFAILED、結果/段階とID/view/記録/実媒体保持。既存UNCERTAINは保持 |
| open/走査/乱数源/メモリ確保/予期しない短いread/close失敗 | 公開・置換前は7。正常記録出力/GET本文を反映せず、処理中状態は上記規則で保持またはFAILED |
| 一時記録の部分write/ファイル同期/close失敗 | 7。完成名へ公開せず実媒体と既存完成記録を保持 |
| link/renameを試み、未変更を確定できる失敗 | 7。確認根拠はC5/注入条件。renameでは段階9を保持し、作成者の生一時媒体だけを後始末する |
| link/rename試行後に未変更を確定できない | 8/当該公開・置換段階。UNCERTAIN、記録/ID/viewと残る生一時媒体を保持し自動削除しない |
| 公開/置換後の親同期・必要なclose・結果照合失敗 | 8/段階10または9。公開・置換を再実行せず照合用記録を保持 |
| 同期済み記録の一時名除去失敗 | 公開操作は0、後片付け残りをMETAで取得。後続META失敗を保存失敗へ読み替えない |
| ID内既知項目/同ID生一時媒体の一部削除後にunlink/同期/close等が失敗 | 7/段階11、部分削除bit。台帳へ記録し、残る記録は同じIDで再確認可能 |
| ID除去後の親同期失敗 | 8/段階10、部分削除情報。再試行時にIDの有無を再確認 |
| 選択中14/15の範囲/読書き失敗 | 従来の戻り1、段階5/6、FAILED。ただし既存UNCERTAINは保持する。guest読込み失敗時は転送先保持 |
| 参照/RELEASE/DETAIL成功・一覧末尾2 | 直前の失敗情報保持。変更操作成功だけが失敗情報を0へ戻す |

ファイル長を先に検査して不正と分かる場合は結果5とし、正しい長さを確認した対象の予期しない短いreadはI/O失敗7として区別する。複数故障では最初の主処理失敗を保持し、既に結果8なら後片付け失敗で7へ変更しない。主処理が成功でも必要なcloseが失敗すれば成功へしない。同期済み完成記録の一時名除去はH4の後片付け扱いを優先する。失敗したCOMMITの生一時媒体の後始末も主処理の結果/段階を保持するが、失敗した保存を成功へ変更する例外ではない。

C4は故障時の期待条件の規約。記録・媒体部品のケース・注入は実装範囲を参照し、VM入口の実績は[VM接続の実装範囲](#vm-stage5)を参照する。全操作の検証完了を意味しない。段階5の意味とUNCERTAIN保持はT3/T4にも反映する。

## C5: host別APIと未変更判定（規約）

2026-12-04の規約。T6とC3/C4のhost処理をmacOS/LinuxのAPIへ対応付ける。以下は資料に基づくAPIの選択規約。2026-12-10時点ではmacOSを対象とし、Linux欄は対応・検証を保留した規約として保持する。記録・媒体操作のmacOS部品確認は実装範囲を参照し、VM接続の実績は[実装範囲](#vm-stage5)を参照し、Linuxのビルド・実I/Oは未実施。最低OS/libc版をこの表だけで対応済みとせず、対象hostで宣言・必要flag・ローカル媒体上の操作が確認できた構成だけを対応対象とする。必要機能が事前に非対応と分かれば結果6、開始後の失敗はC4に従う。

### APIの対応

| 用途 | macOS | Linux | 条件・失敗の扱い |
|---|---|---|---|
| dirfd相対で対象を開く | openat/fstatat/fstat | 同左 | 末尾成分をO_NOFOLLOW/AT_SYMLINK_NOFOLLOWで確認し、開いたfdの種別も検査。通常ファイル/ディレクトリ以外とsymlinkを拒否 |
| ID/一時記録の排他作成 | mkdirat、openatのO_CREATとO_EXCL | 同左 | 一時記録は通常ファイルだけ。既存名を上書きせず、完成/一時記録を再利用しない |
| 走査/削除 | fdopendir/readdir/closedir、unlinkat | 同左 | fdopendir成功後のfdはclosedirへ所有権を渡す。閉じたfdをcloseし直さない。既知項目だけを削除 |
| データI/O/同期 | read/write、fsync、close | 同左 | stdioを混在させず、要求長に満たないread/writeは失敗。必要なファイル同期とディレクトリ同期を別に実施 |
| 完成記録の公開 | linkat(...,0) | 同左 | 同一ID内の一時名から完成名へ作成。完成名を置換しない。呼出し後に親同期し、一時名を除去 |
| 生の一時媒体の置換 | renameat | 同左 | 同一作業ディレクトリ内でdisk.imgへ置換後、親同期・全byte照合。記録ヘッダ付きファイルをrenameしない |
| 64 bitのID候補 | getentropyで8 byte | getrandomで8 byte、flags=0 | macOSは戻り0、Linuxは戻り8だけを成功とする。時刻だけの生成や他の乱数源への暗黙fallbackなし。衝突だけ最大32候補を試す |

macOSのlinkatはflags=0が非対応となるファイルシステムも資料に記載されているため、この規約ではflagを変えて再試行せず明示失敗とする。新規一時記録を作ってからしか判明しない非対応もあり、事前に検出できない失敗を一律に結果6へ変換しない。公開が試行済みなら下記の未変更判定を使う。OS固有のrename交換/排他的renameへ置き換える方式は採らない。

### 公開・置換の未変更判定

- 実APIへ渡す前の故障注入は未実行と識別し、結果7とする。ただし実APIを実行した後にエラーを返す注入は、呼出しが無かったことにしない。
- 対象hostのAPI資料で未変更が保証されるエラーだけを、呼出し後でも結果7とする。候補をlinkatのEEXIST/EACCES/EROFS/EXDEV/ENOENT、renameatのEACCES/EROFS/EXDEV/ENOENTに限定する。実装時に使用するhostの資料・対象種別・flag条件を照合し、確認できない組は8へ倒す。errnoの文字列や、その後のbyte一致だけから未変更と推定しない。
- EIO/EINTRなど上記以外、API呼出し結果自体の喪失、確認失敗は結果8とする。公開/置換後の親同期/必要なclose/結果照合失敗も8。完成名が同期済みの場合の一時名除去だけはC4の後片付け扱いとする。
- closeは戻り値を確認し、同じfd番号のcloseを繰り返さない。EINTRを含むclose後のfd状態の扱いはhostごとの根拠を記録する。無条件のclose再試行やclose失敗の成功扱いを採らず、解放を確認できない構成は対応済みにしない。

T6の単一更新者・ローカル作業場所・通常エラーとVM/プロセス終了後の明示復旧という保証範囲を保持する。ファイルと親ディレクトリのfsync成功を確認するが、OS/機器/電源断に対する追加保証を導入しない。必要APIが使えないとき旧syscallの直接上書きへ戻さない。

### 資料と未実施の確認

- [Linux open/openat](https://man7.org/linux/man-pages/man2/open.2.html)、[Linux link/linkat](https://man7.org/linux/man-pages/man2/linkat.2.html)、[Linux rename/renameat](https://man7.org/linux/man-pages/man2/rename.2.html): 相対操作・公開/置換とエラー条件の参照先。
- [Linux fsync](https://man7.org/linux/man-pages/man2/fsync.2.html)、[Linux close](https://man7.org/linux/man-pages/man2/close.2.html)、[Linux getrandom](https://man7.org/linux/man-pages/man2/getrandom.2.html): ファイル/親ディレクトリ同期、close再試行の問題、乱数取得の参照先。
- Xcode同梱man pageのHTMLミラー: [open/openat](https://keith.github.io/xcode-man-pages/open.2.html)、[link/linkat](https://keith.github.io/xcode-man-pages/link.2.html)、[rename/renameat](https://keith.github.io/xcode-man-pages/rename.2.html)、[fsync](https://keith.github.io/xcode-man-pages/fsync.2.html)、[close](https://keith.github.io/xcode-man-pages/close.2.html)、[getentropy](https://keith.github.io/xcode-man-pages/getentropy.2.html)。Apple公式配布サイトそのものではなく、対象SDKの資料との照合も必要とする。
- [XNUのkern_descrip.c](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/kern_descrip.c)（Appleの公開ソース、2026-12-05取得）: macOSのclose処理で、記述子の解放とエラーを返す順序を確認する参照先。

<a id="c5-evidence-2026-12-05"></a>

### 根拠照合の結果（2026-12-05）

macOSは、macOS 27.2.1のCommand Line Tools SDKに同梱のman page、XNUの公開ソース、APFS上の一時ディレクトリでの動作確認で照合した。XNUのclose処理の順序は、mainブランチと公開済みの最新リリース（xnu-12377.121.6）で同じだった。実行中のカーネル（xnu-13432.41.4）のソースは公開されておらず、照合していない。Linuxは、上記のman7のman pageによる資料の照合だけで、ビルドと実I/Oは行っていない。

| 項目 | macOS | Linux |
|---|---|---|
| close後のfd（EINTRを含む） | XNUのclose処理（`close_nocancel`→`fp_close_and_unlock`）は、`fdrelse`で記述子を解放した後に、ファイルを閉じる処理（`fg_drop`の`fo_close`）のエラーを返す。解放より前にEINTRを返す経路は無い。エラーが返っても記述子は解放済みとして扱い、closeを繰り返さない | close(2)は、Linuxでは記述子をclose処理の早い段階で常に解放し、EINTRの後も閉じていると記す。再試行は誤りとしている |
| 完成記録の公開（linkat、flags=0） | 動作確認で公開に成功し、既存の完成名ではEEXISTで上書きしない。man pageは、flags=0が一部のファイルシステムでエラーになりうると記す（既存の規約どおり明示失敗とする） | link(2)は、既存のnewpathを上書きせずEEXISTを返し、flags=0ではsymlinkをたどらないと記す |
| 呼出し後に未変更とみなすerrno | link(2)は「will fail and no link will be created」、rename(2)は「will fail and neither of the argument files will be affected」とし、その一覧に規約の候補（linkatのEEXIST/EACCES/EROFS/EXDEV/ENOENT、renameatのEACCES/EROFS/EXDEV/ENOENT）がすべてある。これらは結果7としてよい | link(2)・rename(2)に、エラー時に変更が無いことの明記を確認できなかった。規約どおり、呼出し後のエラーは結果8とする |
| 排他作成・相対操作 | mkdirat・openat（O_CREAT\|O_EXCL）は既存名でEEXIST、O_NOFOLLOWはsymlinkでELOOP、fstatat（AT_SYMLINK_NOFOLLOW）でsymlinkを識別できた。fdopendir後の記述子はclosedirで閉じる（man page・動作確認） | 資料のみ |
| 同期 | ファイルとディレクトリのfsyncがともに成功した。man pageは、fsyncがドライブ内の物理書込みまでは保証せず、強い保証にはF_FULLFSYNCを使うよう記す。T6の保証範囲（OS・機器・電源断による喪失を追加保証しない）の内側なので、fsyncのままとする | fsync(2)は、ディレクトリ項目の永続化には親ディレクトリの記述子のfsyncも要ると記す。T6の手順と一致する |
| 実媒体の置換（renameat） | 同じディレクトリ内でdisk.imgへの置換と、親ディレクトリのfsyncに成功した | 資料のみ |
| IDの乱数 | getentropyの8 byteで成功した。man pageは256 byteを超えるとEIOと記すが、実機ではEINVALだった。規約は8 byteだけを使うので影響しない | getrandom(2)は、flags=0で256 byte以下なら要求長を返し、乱数源の初期化前はブロックすると記す。短い戻りも検査する |

この照合で、macOSについてはC5のAPI選択と、close(EINTR)後の資源解放の根拠がそろった。対応済みの宣言は、実装後の独立ビルドと実I/Oの検証（D6/D7）を経て行う。

未実施: Linuxでの独立ビルドと実I/Oの確認。VM入口の故障注入と固定ケース台帳は[部分実績](#vm-stage5)を参照する。媒体部品の注入と台帳は[2026-12-06の範囲](#media-stage4)を参照する。記録基本部品の実装と台帳は上記の実装範囲を参照。C5の規約化と上記の資料照合だけで、これらを実施済みにはしない。Linuxは、実機でのビルドと実I/Oを確認するまで対応を宣言しない。2026-12-10時点ではこのLinux検証は保留であり、macOSでの完了条件には含めない。

## C6: 故障注入方式（規約）と固定ケース台帳（確認計画）

2026-12-04、故障注入方式を規約、固定ケース台帳と照合を確認計画とする。H5/C4の計画を、C3/C5のI/O境界を使う検証方法へ具体化する。以下は全体の規約/確認計画で、記録基本部品の実績は実装範囲へ分けて記載する。媒体部品は2026-12-06の実装範囲まで検証済み。VM入口のmacOS実績は[実装範囲](#vm-stage5)へ分け、host全体の対応済みの証拠とはしない。既存050のhost/VMで同じベクトルを使う方法と、052の隔離作業場所/独立期待値による比較方法を基準にする。

### テスト専用I/O境界

- `recovery-host.h` から呼ぶOS I/O/乱数/確保・解放を薄い内部境界へ集約し、テストビルド時だけコンパイル時の差替えを許す。通常ビルドには注入設定/実行時の故障分岐を残さず、C1の公開6関数とC3の9helperの型を変更しない。
- 差替え対象はopenat/fstatat/fstat/mkdirat、fdopendir/readdir/closedir、read/write/fsync/close、linkat/renameat/unlinkat、host乱数、malloc/freeに相当する境界とする。VMのレジスタ・guestメモリを変更して故障を作らない。
- 注入設定はテストプロセスのfixtureだけに置く。製品のVM状態をglobal共有へ変えない。1つの名前付きケースを1プロセス/専用一時ディレクトリで実行し、同ケース内の複数呼出しで保持/再確認/RELEASEも調べる。親子VMの非共有ケースも含むが、他ケースの注入設定や媒体を共有しない。
- 注入点を操作/helper/対象種別/段階/同一境界の呼出し位置で指定し、実APIを呼ばず失敗する前段注入、実API成功後にエラーを返す後段注入、短い転送、戻り値喪失を区別する。後段のlinkat/renameatでは実際の公開/置換が起きたfixtureを結果8として照合する。
- close/closedirのエラー注入では実際の解放を一度行ってからエラーを返すケースを用意し、解放回数とfd再利用後の二重closeがないことを確認する。これは実hostのclose(EINTR)後の解放保証の代用にせず、C5の資料/動作確認を別に行う。未解放のfdを放置して「close失敗の確認」としない。
- read/writeの短い転送は実際に短いbyte列を読み書きし、媒体・一時記録の実物を照合する。read失敗でGET_BODY転送先へ反映せず、部分writeを完成記録に昇格しない。検証側の読込みまで故障差替えを掛けない。

### 固定データと初期ケース（確認計画）

IDは `0011223344556677` / `8899aabbccddeeff`、名前は `memo.txt`、本文はhex `41 0A 0A 42 0A` を基本とする。媒体は各offset iを `i mod 256` とした8,192 byteと、その全byteを反転したものを使い、hostがFSを解釈しないことも確認する。VM側FS/行形式の統合用には仕様から独立に作る有効fixtureを別に用意し、host用の任意byte媒体を正常FSとして扱わない。

記録ヘッダ/CRC/期待媒体は検証側の独立したfixture生成と既知データから作り、製品の記録生成/CRC/FS処理を期待値生成に使わない。VMメモリは0xA5で満たし、要求128 byteを0化して必要入力を設定、入力値を無視する応答32 byteは0xCCで埋める。事前拒否では呼出し直前の全メモリを保持、検査後の応答はH2の有効範囲だけを比較する。

| 初期ケース名 | 固定入力/注入 | 期待 |
|---|---|---|
| REQ_LAST / REQ_OVER / REQ_UINTMAX | DETAIL要求先0xFFF80 / 0xFFF81 / 0xFFFFFFFF | 先頭だけ成功0、他は1。引数不正でI/O/全guestメモリ変更なし |
| BODY_LAST / BODY_OVER / BODY_OVERLAP | 要求先0x5900、本文先0xFFE00/0xFFE01、長さ512。重なりは本文先0x5900/長さ1 | 最終有効範囲だけ転送可能、他は1で全メモリ保持 |
| GET_EMPTY / GET_CAPACITY_ZERO | 正常body記録の本文0 byte/基本5 byte、GET容量0 | 空は0、非空は1/段階1で応答あり・転送先保持 |
| BODY_LENGTH / NAME_LENGTH / ID_FORM | 本文0/512/513、名前31/32 byte、正しい小文字16進ID/大文字ID/終端不正 | 境界内だけ許可。文字列/長さの事前拒否と記録の形式不正を区別 |
| STATE_OPERATION | H3の15操作×7状態、操作ごとに有効入力を準備 | H3の許可/拒否とH2の出力を独立表で比較。状態だけで結果0を仮定しない |
| OWNER_VARIANTS | Bで新IDあり/なし、同一/別ID、本文の二度目公開 | 所有条件と事前拒否時のview/ID保持を比較 |
| ID_LIMIT / ID_COLLISION / SCAN_LIMIT | 63→64/64で作成、乱数候補32回衝突、専用場所/ID内の走査上限・未知項目 | 保持上限拒否3、衝突候補を無制限に試さない。走査回数が128/既知6を超えず、未知項目を消去/追跡しない |
| RECORD_READ_VARIANTS | bodyだけ正常、他種別不正、ヘッダ/CRC/全長不正、正常長確認後の短いread | GET_BODY独立性、形式不正5と予期しないI/O失敗7、転送先保持 |
| PUBLISH_PRE / PUBLISH_POST | 公開前write/fsync/close、link前失敗、link成功後にEIO返却、親同期失敗 | 公開前7/確定不明8を区別。完成名/一時名/IDと状態を照合 |
| REPLACE_PRE / REPLACE_POST | ID別生一時媒体write/fsync/close、rename未変更確定7、rename成功後EIO、親同期/照合失敗 | 試行前/未変更確定7で作成者だけの後始末と主結果/段階保持、8で残置保持。after/実媒体の全byte比較 |
| CLEANUP / DELETE_PARTIAL | 記録/生一時媒体の後始末失敗、ID内既知項目/同ID生一時媒体の一部除去、両親同期/必要close失敗 | META/LIST_NEXT bit1とDELETE_CHECK 104=0、部分削除7/同期不確定8を区別。ID保持/除去順、他ID・実媒体保持 |
| COMMIT_CHECK_BOUNDARY | SAVE/RESTOREの公開前種別拒否6、after公開後再検査5/種別再検査6、DETAIL/再COMMIT/RELEASE | 公開前の結果6/段階8はview保持、公開後の結果5/段階7・結果6/段階8はFAILED。結果8はUNCERTAIN維持。資源/記録保持と再COMMIT拒否を確認 |
| TEMP_ID_RESTART | 同ID既存生一時媒体、作成者/非作成者、残置した別ID、プロセス終了後の再照会/明示DELETE | 既存項目の上書き/再利用/自動削除なし、別IDの保存/媒体復元継続、残置を照会して明示削除。記録状態100/対象外媒体を保持 |
| UNCERTAIN_REFERENCE / RELEASE_DETAIL | 確定不明後の参照I/O失敗、DETAIL、RELEASE、再照会 | UNCERTAINと直近の失敗を分離。RELEASE後PLAINでも記録/失敗情報を保持 |
| LIFETIME / CHILD_ISOLATION | 終了/EOF/命令エラー/monitor復帰/再初期化/子解放と、通常/処理中の子起動 | host資源解放/公開記録保持、処理中拒否、通常の子は独立PLAIN |

この表は初期ベクトル群で、実行件数ではない。C4の各操作×該当I/O境界×各故障位置へ展開し、同種の別呼出し位置、各公開種別、全長/CRC破損箇所、主処理失敗+close失敗等も名前付きケースとして台帳化する。15×7は状態表の組合せであり、所有条件/末尾/境界/故障の追加ケースを含む総件数ではない。

### 台帳・照合・完了条件（確認計画）

台帳にはケース名、H5群/C4行、操作/開始状態、fixture、注入点/実API実行の有無、期待R0/段階/補助出力/終了状態、変えてよいguest領域、期待ファイル集合/全byte、fd/確保解放回数、host情報、結果/生ログ参照を記録する。実装前に期待欄を埋め、実行結果から期待欄を作らない。未実装ケースを成功や件数へ含めない。

同じABIベクトルをhost部品と統合VM入口で確認し、host別の独立ビルドと実I/O確認、C5のerrno/close根拠照合を別に記録する。各ケース後に対象外ID・既存媒体・予約領域の保持を全byteで照合し、CRC/サイズだけで一致としない。テストだけの後片付けは専用一時場所のみに限定し、製品のRELEASEが記録を消した証拠にしない。

C6は差替え方式の規約と台帳/固定ケースの確認計画であり、記録・媒体部品とVM入口のテストソース・台帳は作成済みで、Linux確認は未実施。H5/C4の検証計画を保持する。editorの通知/解析/照合UI・復旧経路と確認計画は以下の参照先に従う。2026-12-04、[D4-A入力解析/確認解除](053-disk-multiline-editor.md#d4-input-proposal)を規約とした。2026-12-04、[D4-B操作通知/一覧・照合UI](053-disk-multiline-editor.md#d4-output-proposal)を規約とした。2026-12-04、[D5復旧呼出し順/状態保持](053-disk-multiline-editor.md#d5-recovery-flow)を規約とした。[D6部品/接続/復旧検証](053-disk-multiline-editor.md#d6-recovery-tests)と[D7生成物/回帰条件](053-disk-multiline-editor.md#d7-artifact-tests)は未実行の確認計画として参照する。
