## アプリの説明
規則正しい生活が送るためのToDoアプリ。毎日決まった時間にやるべきことを設定すると、その時間にpush通知される。
1日の最後に今日できたこと、できなかったことを振り返って、達成率を記録できる。

## 設計方針
以下の4つのレイヤーに分けました。
- ui
- usecase
- repository
- model

Global stateはriverpod、Local stateはhooksで管理しました。

## 動作環境
Flutter 3.38.1
