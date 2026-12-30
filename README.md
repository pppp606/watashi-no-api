# 私のAPI

「私の〇〇」シリーズの LLM の API キーと使用額を、1か所で管理する iPhone アプリ。利用者は作った本人だけ。

画面は1つで、「LLM」（使用額、キー、上限、単価）と「連携」に分ける。使用額の内訳と単価は折りたたむ。

- **キー**：Anthropic・OpenAI・Gemini の API キーを保存・表示・削除し、接続テストをする。キーはシリーズ共有のキーチェーン（アクセスグループ `X533C52QFM.watashi.shared`、この端末だけ・`AfterFirstUnlockThisDeviceOnly`）に置き、シリーズの各アプリが読む。開くたびに保存済みのキーを確かめ（モデルの一覧を取るだけで費用はかからない）、「使えます」「使えません」と、拒まれたときの各社の説明文を出す。
- **キーの更新**：Anthropic のキーは30日で作る前提で、保存した日（キーチェーンの更新日時）から数えて残り日数を出し、25日後の朝9時に通知する。実際の期限ではなく推定なので、キーは作った日に保存する。同じキーを保存し直しても数え直さない。30日を過ぎても使えているキーは期限がないと見なして日数を出さない。
- **使用額**：各アプリが LLM を呼ぶたびに、トークン数をシリーズ共有の App Group（`group.local.watashi.shared`）の `usage/<アプリ名>.jsonl` に1行ずつ書く。私のAPI はそれに単価を掛け、今月の合計・アプリ別・モデル別・月ごとを出す。各社の請求額ではなく、記録したトークン数からの見積もり。
- **上限**：月の上限（円）を決めると、各アプリは上限に達した月は LLM を呼ばず、端末内の処理だけで動く。
- **連携**：外部サービス（Google、将来は Slack など）と連携するアプリ（今は私のQR の Gmail）の連携先・状態・最終確認日時を出し、行をタップするとそのアプリの接続・解除の画面を開く（URL スキーム）。状態は各アプリが App Group の `links/<アプリ名>.json` に書く（SeriesShared の `SeriesLink`）。トークン・メールアドレスは共有しない。
- **単価**：100万トークンあたりのドル（入力・出力・キャッシュの読み出し・書き込み）と為替。初期値は各社の公開価格（2026-12-25 に確認）。モデルIDの頭の文字列で引き、いちばん長く一致したものを使う。

## シリーズの各アプリがすること

決まりは watashi-no-kihon の `Sources/SeriesShared/SeriesShared.swift`（Swift パッケージ `SeriesShared`）にあり、各アプリはそれを参照する。

1. entitlements に `keychain-access-groups: $(AppIdentifierPrefix)watashi.shared` と `com.apple.security.application-groups: group.local.watashi.shared` を足す。
2. キーは `SeriesKeychain().read(SeriesShared.keyAccount("anthropic"))` で読む。キーの入力欄はアプリに置かない。
3. LLM を呼んだら `SeriesUsageLog.append(SeriesUsage(...))` で記録する。`app` はアプリの表示名。
4. 呼ぶ前に `SeriesBudget.isOver()` を見て、上限に達していれば呼ばない。

## 利用状況のログ

- `SeriesLog`（SeriesShared）で、アプリ自身の `Library/Logs/series/<日付>.jsonl` に書く。30日より古いファイルは起動時に消す。定期点検（watashi-no-kihon/review-routine.md）で Mac から取り出して読む。
- 書く：起動、前面/背面、画面（ホーム・キー・上限・単価の編集）と滞在秒、操作（キーの保存・削除・表示、接続テスト、上限・単価の保存・削除、内訳と単価の開閉、再読み込み）、接続テストと自動の確認の結果（プロバイダー・成否・状態コード・拒まれた理由の決まった語・モデル数・秒）、更新の通知を入れたか、エラーの場所と種類。
- 書かない：API キー、単価のモデル名、金額、エラーの本文。

## 構成

```
App/                      画面（1画面と、キー・上限・単価の編集）
Packages/APIKit/          （SeriesShared・WatashiUI は ../watashi-no-kihon のパッケージを参照）
  Sources/APICore/        集計と接続テスト
  Tests/APICoreTests/     単価・集計・記録・上限のテスト
design/make-icon.swift    アイコンの書き出し（鍵穴の一筆書き）
project.yml               XcodeGen の定義
```

## 出典

- 単価：Anthropic（https://platform.claude.com/docs/en/about-claude/pricing）・OpenAI（https://developers.openai.com/api/docs/pricing）・Gemini（https://aistudio.google.com/docs/pricing）の公開価格。Gemini 3.8 / 3.6 Flash は 2027-01-01 からの単価

## 実装の状況

- 実装済み：キーの保存・表示・削除・接続テスト、使用額の集計、月の上限、単価と為替の編集、連携の一覧、ユニットテスト
- 未確認：実機でのシリーズ間の共有（私のランとの間で確認する）、連携の行から私のQR を開くこと
