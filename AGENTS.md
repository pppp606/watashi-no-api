# 「私のAPI」— 開発指示書

「私の〇〇」シリーズの LLM の API キーと使用額を1か所で管理する iPhone アプリ。利用者は開発者本人だけ。仕組みは README を参照。

シリーズ共通のドキュメントは別のリポジトリ watashi-no-kihon（~/Dev に並べて置く）にある。作業の前に `../watashi-no-kihon/series-instructions.md`（シリーズ開発時の指示まとめ）と `../watashi-no-kihon/watashi-ui.md`（シリーズ共通のデザイン仕様）を読む。series-instructions.md の指示はすべて適用する。

- 共有の決まりの正本は `Packages/APIKit/Sources/SeriesShared/SeriesShared.swift`。変えたら、各アプリの写し（私のラン `Packages/RunKit/Sources/RunServices/Series/`、私の山 `Packages/WatashiCore/Sources/WatashiServices/Series/`）も同じ内容にする。

## 本人が出した指示（私のAPI）

- シリーズの LLM の API キー（Anthropic・OpenAI・Gemini）と使用額を1か所で管理する。Gemini は使うアプリがまだなくても、評価の候補から外さないために置いておく。画面は1つ：今月の使用額（アプリ別・モデル別）、月ごと、キー（保存・表示・削除・接続テスト）、月の上限と為替、単価（折りたたみ、行のスワイプで削除）、出典。
- 使用額は各社の請求額ではなく、各アプリが記録したトークン数に単価を掛けた見積もり。単価の初期値は各社の公開価格で、モデルIDの頭の文字列で引く（いちばん長く一致したもの）。
- 上限は初期値なし。上限に達した月は、各アプリが LLM を呼ばずに端末内の処理だけで動く。
- アイコンは鍵穴の一筆書き（左下から脚を上げ、頭の輪をいびつに手で回して、脚の付け根の手前で止める。輪は閉じず、右の脚はない）。
