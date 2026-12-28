# 振り返りカードの申請準備案（#112）

## このバージョンの新機能 / What's New

Pro では、1 レースの目標タイム、実際の補給、レース中の問題を 1 枚の画像にまとめられます。プレビューで内容を確認してから、PNG を保存・共有できます。一般メモは含まれません。

With Pro, turn your goal time, actual fueling and race issues for one race into a single image. Preview it before saving or sharing the PNG. Your general memo stays private.

## テスト情報 / What to Test

- レース詳細の「問題と実際の補給を記録」で補給を入力し、Pro で振り返りをプレビュー。未保存の入力と大会名が含まれ、一般メモは除外されることを確認。ファイルに保存し、戻って編集をキャンセル。元の記録と保存画像を別々に開き直す。
- In race details, choose “Record problems and actual fueling”. Edit a fueling entry, then choose “Preview race recap” with Pro. Check the race name and draft entry are visible and the general memo is absent. Save to Files, go back and cancel the edit. Reopen the PNG and verify the race still has the original entry.
- 日英で目標なし、地点なし、長い大会名、各種 5 件以上を確認。長文は末尾省略、各種最大 4 件。実ゴールタイムとタイム差は保存データにないため表示しない。
- In both languages, check missing goals and distances, long names and more than four entries per category. Expect truncation and up to four entries per category. Finish time and time difference are unavailable.
- 無料では振り返り入力を継続でき、カードは Pro 案内になる。共有先には送信しない。Check that free users can still edit entries and see the Pro offer for export. Dismiss the share sheet without sending.

## 配布前

Simulator の結果は署名済みアーカイブの証跡に使えない。現行の Apple 側履歴、固有の版とビルド、対象コミット、本体・拡張の署名と版一致、審査利用可否、既存内部グループの範囲、自動配布と公開設定を再確認する。審査提出・公開は行わない。

## #112 統合QAの手順と証跡（申請文には含めない）

[旧成功例](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52233518778/job/161526500401) は `46c9a2f`。
`2ac8888` では [UI 5件](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52279067527/job/161674513794) が成功した一方、
[Files](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52279067527/job/161674514238) は LocalStorage を確認できず保存前に失敗。
同じ Xcode 26.6、iPhone 17e Simulator、iOS 26.5 での差で、原因は未確定。対象 SHA ごとに結果を記録する。

- Files は使い捨て Simulator の合成レース限定。ピッカーのバー、端末内プロバイダ、同じバー内の「このiPhone内」と操作可能な保存ボタンを順に確認する。未確認なら書き込まず失敗。外部送信なし。
- 保存後に編集をキャンセルし、元の Water とプレビューからの 7824 の消失を確認する。アプリの一時ファイルを除外して実ファイル1件を再読込。1080×1350 の単一 PNG、OCR で Warning race・Water・7824 の存在と Private・memo の不在、単体で一般メモ有無の画像一致を確認する。
- `RaceFuelMemo` の既定 `RaceFuelMemoAll` は従来の UI・単体ターゲットの全件。言語指定や選別は追加しない。変更前後で同一環境の既定テスト ID 集合を照合し、既存フィルター・日本語単体・英語 UI も確認する。
- [2868279 の単体ログ](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52287678461/job/161703155642) では CLI の日本語指定だけで「4時間0分0秒」の期待に英語が返り、PDF 検証も失敗した。unit は非既定の `RRMJapaneseUnits` で language=ja、region=JP を明示する。既存の日本語・PDF の期待値は維持し、XCTest 60件と Swift Testing 70件を確認する。xcresult は合計130、成功130、失敗0、スキップ0が必須。ProStoreKitIntegrationTests の2件だけを従来どおり ask と refund に分ける。
- GitHub Actions は標準 macos-26、独立した5ジョブ、同時実行上限2。前回未実行の files と変更した unit を先に定義する。割当順や容量は保証されない。Ask to Buy は別の Simulator で実行する。
- refund は非既定の `RRMCloudRefund` と対象メソッドを明示し、購入、取引完了、同一アプリプロセス内での ProStore 再生成、権利再取得、復元、返金通知、権利消失を既存のローカル SKTestSession で検証する。アプリ終了・再起動は対象外。状態確認15秒、専用 plan 全体180秒、CI ステップ10分。ja-JP の診断ログと成功1件・失敗0・スキップ0を必須とする。

### Xcode Cloud の前提

専用 scheme は ASC で未検出。既存 scheme から非既定 plan を選べるかは未確認。
Dot が対象 SHA、無料枠、単独の Test アクション、1台の Simulator、反復・並列なしを確認し、
`RaceFuelMemo` → `RRMCloudRefund` を明示選択できる場合だけ診断する。
Use Scheme Settings は既定全件のため診断には使わない。アーカイブ・配布なし。
実 SHA、機種・OS、対象 ID、開始・終了、段階ログ、xcresult を照合し、未実行・スキップ・欠落は合格に含めない。
GitHub の必須5ジョブと独立レビューは同じ SHA で別途確認する。
