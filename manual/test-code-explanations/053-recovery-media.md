# Day 53関連: host媒体保存・復旧部品の検証

2026-12-06、[媒体処理の改訂規約](../specs/053-recovery-host-services.md#media-open-questions)に合わせ、ID別生一時媒体の後始末・残置の照会/明示削除、DELETE_CHECKの104=0、COMMIT公開前後の失敗状態を部品検証しました。

[host仕様](../specs/053-recovery-host-services.md#media-stage4)の媒体処理を、VMへ接続する前に検証します。[実行手順](../../programs/README.md#recovery-media-parts)の専用ターゲットで、公開dispatchとC3の媒体helperを呼びます。VMのSYSCALL 16・14/15やguestのFS処理を呼んだ結果とは区別してください。

## 保存・復元で所有するもの

BEGIN_SAVEは正常なbody.recを確認してから実媒体8,192 byteを読み、before.recへ公開します。保存前のコピーと編集用コピーは別々に確保し、準備成功後にだけSAVE_VIEWへ切り替えます。試験用driverのmode 5は編集用コピーへ固定byte列を書き込むだけで、保存前コピーと実媒体を変更しません。

OPEN_BEFOREは検査済みbefore.recのpayloadを復元元として所有します。別の新IDを確保し、BEGIN_RESTOREで現在の実媒体をそのIDのbefore.recへ退避します。媒体欠落時はこの退避だけを省略し、長さが不正なら復元元と現媒体を保持して拒否します。

COMMITはafter公開前にdisk.imgの種別を検査し、after.recを公開し、再読込みしたpayloadとの全byte一致を確認してからrh_replace_diskを呼びます。所有IDの生一時媒体.vm-disk-<id>.tmpの排他的作成、全長・内容・同期・closeと置換直前の種別再検査、disk.imgへのrename、親同期、実媒体の全byte再読込みの順です。既存一時名は上書き・再利用しません。置換前失敗と未変更を確定した結果7では、その呼出しが作成した生一時媒体だけを後始末し、主結果/段階を保持します。結果8では残置を自動削除せず、META/LIST_NEXTのbit1と同IDの明示DELETEへ接続します。完成記録は保持します。after公開前の種別拒否6はviewを保持し、公開後の再検査5/種別拒否6はFAILEDとして再COMMITを拒否します。

失敗で保持するviewやIDは、明示RELEASEまたはdisposeで解放します。これらは媒体の置換・記録削除を開始しません。UNCERTAIN後の参照I/O失敗は状態をUNCERTAINに保ち、直近の失敗情報だけを更新します。

## 独立したbyte列と期待値

媒体はoffset iをi mod 256にした列と、その全byteを反転した列です。FSとして解釈できることを条件にせず、hostが媒体内の名前やLF形式を解釈しないことを確かめます。Pythonのstructとzlib.crc32で期待記録を作り、製品のCRCや記録生成を期待値に使いません。

各ケースは専用プロセス・一時ディレクトリを使います。呼出し前に期待応答、状態、guestメモリのSHA256、ファイル集合と期待byte列を決めます。呼出し後はguest全メモリ、両view、全ファイルとディレクトリ・symlinkの集合を照合します。別IDと無関係なhostファイルも全ケースで置き、全byte保持を確かめます。台帳のファイルSHA256は記録用で、実際の比較は全byteで行います。

## 故障・削除・資源解放

2026-12-06の検証は516プロセスケース・1,250呼出しです。記録基本部品の既存396ケース・458呼出しは別の専用ターゲットで保持します。

媒体テストにはヘッダ各byteとCRC再計算後の不正field、全長とpayload CRC、INSPECTの6結果、媒体欠落/サイズ不正、状態/所有違反、公開前後、各COMMITのopen/close位置、BEGINのclose位置、短い転送、置換前後の照合不一致、同期失敗、部分削除の再試行を含みます。DELETEはID内の既知6項目と同IDの生一時媒体1個を全て事前検査し、未知項目やsymlinkを削除前に拒否します。生一時媒体を除去し作業ディレクトリの同期/closeを確認してからIDを除去します。途中失敗ではIDを残して再試行でき、DELETE_CHECKの104は成功/失敗とも0です。ID除去後の親同期・必要なcloseの不確定は結果8・段階10、部分削除の補助bitを返します。

試験用マクロだけでI/Oを差し替えます。rename前の未実行失敗と、実rename成功後のEIOを分けます。追加ケースは、実renameatを存在しない親への宛先で呼んだENOENTと、その呼出し後にEIOを返す注入を区別し、未変更確定7の後始末と確定不明8の残置保持を検証します。種別境界では実fstatat後に試験用statの種別を非対応へ変え、afterの再読込みではCRC不正と、CRCを独立再計算したpayload不一致を分けます。read/writeの短い転送は実際に短いbyte列を読み書きします。結果照合の破損注入は読込み先の試験バッファだけを変え、実媒体を壊して故障を作りません。複数故障では短いwriteとclose、置換後の確定不明とclose、部分削除とclose、UNCERTAIN後の参照失敗を確認します。

close/closedirの注入は実解放後にEINTRを返します。各呼出しのfd残り0、ケース終了時の確保残り0、open/close回数一致と二度のdisposeを検査します。これは実hostのclose保証の代用ではなく、C5の根拠と分けて扱います。

## 通常のOS境界と未確認の境界

故障マクロなしでもhelper等の30ケース・45呼出しを実行します。別のnativeテスト2ケースでは実host乱数のIDで保存→媒体復元を行い、通常媒体と欠落媒体からの復元について、全記録のヘッダ/CRC/payloadと最終媒体を独立した期待値と比較します。

記録用台帳はbuild/recovery-media-cases.json、build/recovery-media-helper-native-cases.json、build/recovery-media-native-cases.jsonです。ここまでのhost部品検証と、VMの入口・ブロック接続・終了/親子経路、Linux、新editorの全体検査は別です。H5/C4/C6・D6/D7全体を完了した意味ではありません。
