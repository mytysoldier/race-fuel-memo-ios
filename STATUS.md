# Running Race Mate 開発状況

- 最終更新: 2027-01-01 (JST)
- 対象: iOSアプリ Running Race Mate（リポジトリ `mytysoldier/race-fuel-memo-ios`）

## 公開・審査ステータス

| 項目 | 内容 |
| --- | --- |
| App Store公開中バージョン | **1.2.8**（2027-01-01 19:47 JST の手動リリース。日本の公開ページで 1.2.8 を確認） |
| 公開URL | https://apps.apple.com/jp/app/running-race-mate/id6790132508 |
| 1.2.8の更新内容 | 寒い日・雨の日の持ち物例、トイレやエイドなどの個人用メモ。個人用メモは共有カードに含めない |
| 過去の公開版 | 1.2.7（2026-12-30公開）、1.2.6（2026-12-13公開）。1.2.5（2026-12-07公開）は入力案内と補給説明の改善、「ランの足あと」への案内 |
| リポジトリ内バージョン（#122 の候補） | `MARKETING_VERSION = 1.2.9`、`CURRENT_PROJECT_VERSION = 1`（アプリとWidgetが継承する版番号） |
| 審査・公開 | 1.2.8 (1) は実機確認・審査を経て公開済み（[#108](https://github.com/mytysoldier/race-fuel-memo-ios/issues/108)）。1.2.9 (1) は掲載画像刷新用の版番号準備段階。ビルド・素材登録・審査提出・公開は未実施。審査提出と公開は別のGOを待つ。 |
| GitHub | 公開1.2.8のソースは PR #121 マージ済み（`bd4f6ae0cf13f965e75511445c295d60b4e0764e`）。#122 で画像刷新の次版を準備する。 |

### バージョン差分

- 公開ストアは **1.2.8**、#122 の候補は **1.2.9**。公開1.2.8のコードを基準に版番号のみ更新し、機能・依存・課金・配信地域は変更しない。
- 1.2.2 以降の提出では、アーカイブ時にバージョンを指定し、ソース上の `MARKETING_VERSION` を上げていない運用が続いていた（例: PR #105 で署名付き 1.2.6 (1) アーカイブを作成）。
- 依頼時点の共有では「ストア公開中は 1.2.5」とあったが、2026-12-20 の公開情報では 1.2.6。
- 1.2.7 (2) の実機QAで #117 を検出した（12/29時点では修正版の配布未実施）。

## 課金状態

- 無料＋買い切り Pro（StoreKit 2、非消耗型）。
- 商品: Running Race Mate Pro。商品ID `com.mytysoldier.RaceFuelMemo.pro`。
- 日本のストア表示価格: ¥600。米国ストア表示: $3.99。
- 販売地域: 175の国と地域（アプリ本体、および 2026-12-08 に Pro 商品も175地域へ変更した記録が #94 にある）。
- 英語の商品情報は 2026-12-08 に審査提出した記録がある。承認・各国での購入可否は、その後の Issue 上では未確認のまま。
- 実機 Sandbox の新規購入・異常系は #47 で未完了。購入テストは従来のユーザー指示により実施していない記録がある。

## 進行中の作業 / 主なオープンIssue

- [#122](https://github.com/mytysoldier/race-fuel-memo-ios/issues/122)：1.2.9 掲載画像刷新。実UIに即した日英素材の確認、版番号更新、候補ビルド、掲載画像の登録準備。審査・公開は別の承認を待つ。

- [#108](https://github.com/mytysoldier/race-fuel-memo-ios/issues/108)（12/30 GO）冬・雨レース支度。子Issue #120、[PR #121](https://github.com/mytysoldier/race-fuel-memo-ios/pull/121) で任意の持ち物例と非共有の個人用メモを追加。旧保存・下書き互換、重複、無料画面の保存・再起動、カード非出力、複製保持を検証。実装head `4ca3af545ad76c68b637b561b0531197bbf41efd` の [QA証跡](https://github.com/mytysoldier/race-fuel-memo-ios/pull/121#issuecomment-8216103085) は Debugビルド、Swift Testing 74件・XCTest 22件・無料UI 1件成功。GitHub Actions 2件は対象外でSKIPPED。その後 PR #121 はマージ、1.2.8 (1) は署名・本人限定配布・実機確認・審査提出を経て2027-01-01に公開済み。詳細は #108 の進捗記録を参照。

- #117（#106 実機QA）問題・補給の各行に削除ボタンを追加。スワイプも維持。実装・テストの最終コミットは `af98a9b76f68956b3fff4b8f3d530dd2fb5f0966`。[PR #118](https://github.com/mytysoldier/race-fuel-memo-ios/pull/118) の `a430525` は独立レビュー指摘なし（Dot確認）。CI追加後の最新headと再レビュー依頼はPRを参照。
- #117 検証は Linux で差分の空白チェックと日英の削除ラベル照合に成功。#112 専用CIはスキップ。[#117 専用macOS CI](https://github.com/mytysoldier/race-fuel-memo-ios/actions/workflows/review-delete.yml) でDebugビルドと `testFreeReviewDeleteAndSave`、`testReviewDeletePreviewAndCancelEnglish` を実行し、xcresultで成功2・失敗0・スキップ0を確認する。
- #106（12/28 GO）Pro振り返りカード。#110 で単一レースの目標と補給・問題の記録から1枚PNGを生成する処理とテストを追加。実ゴールタイムは未保存のため実タイム・差は省略。一般メモは出力しない。
- #111 で補給の振り返りからProプレビュー・ファイル保存・共有を追加。編集中の記録を使用し、レース保存は従来どおり別操作。検証結果と独立レビューは対象PRの最新headで確認。実機、実購入、審査・公開状態は未確認。

2026-12-20 時点のオープンIssueは次の10件。番号は GitHub で確認したものだけを書く。

### 次のリリース候補

- [#103](https://github.com/mytysoldier/race-fuel-memo-ios/issues/103) 次のリリース候補：ウルトラ（50km・100km）のペース計画を選びやすくし、エイドごとの到着目標と関門余裕を見やすくする
- [#106](https://github.com/mytysoldier/race-fuel-memo-ios/issues/106) 次のリリース候補：年末・レースの振り返りを1枚のシェア画像（振り返りカード）にまとめる

### 公開済み機能の受け入れ・残確認

- [#57](https://github.com/mytysoldier/race-fuel-memo-ios/issues/57) Race DayモードとLive Activityを実装する  
  実装は PR #104 / #105 で `main` に入り、ストア 1.2.6 でも公開済み。Issue は受け入れ確認継続のため OPEN。実機の Live Activity、通知到着、通知拒否時の挙動は PR #104 時点で未確認。
- [#94](https://github.com/mytysoldier/race-fuel-memo-ios/issues/94) 次回審査に向けて無料体験とPro購入導線を改善する  
  ラベルは `release:1.2.6`。距離修正導線は PR #102 で入り、1.2.6 のストア更新内容にも含まれる。Issue 自体は OPEN。
- [#72](https://github.com/mytysoldier/race-fuel-memo-ios/issues/72) 「ランの足あと」との併用案内を追加する  
  アプリ内案内は PR #100。1.2.5 以降のストア説明文にも姉妹アプリへの一文がある。実機でのリンク確認と VoiceOver 確認は Issue 上まだ未完了。

### 計画・検証・保留

- [#43](https://github.com/mytysoldier/race-fuel-memo-ios/issues/43) Running Race Mate Pro買い切り機能を導入する（親Issue）
- [#47](https://github.com/mytysoldier/race-fuel-memo-ios/issues/47) StoreKit Sandbox検証とApp Store提出準備を行う
- [#58](https://github.com/mytysoldier/race-fuel-memo-ios/issues/58) レース実績入力と計画対実績の振り返りを実装する（依存: #57。ラベル `release:1.2.8`）
- [#76](https://github.com/mytysoldier/race-fuel-memo-ios/issues/76) 東京マラソンを選択してコース・標高を設定できるようにする（データ出典と利用条件の確認が先）
- [#90](https://github.com/mytysoldier/race-fuel-memo-ios/issues/90) iPhone Duo・iOS 27の画面適応と申請準備を行う

姉妹アプリ側の関連: 走行中の補給通知は `mytysoldier/race-fuel-timer`。#106 のコメントで、前半オーバーペース時の補給リマインドは姉妹アプリ側の次のリリース候補（race-fuel-timer#242）とされている。

### #112 統合QA（PR #115、12/28–29）

- `46c9a2f` の GitHub Actions は単体130件、日英UI5件、Files実保存とPNG再読込・OCR、Ask to Buy が成功。購入・ProStore再生成・復元・返金は3回ともランナー割当前にキャンセル。
- 同SHAの Xcode Cloud Build 1 は47分で失敗（24 Test Failures、警告5件）。英語環境で日本語を期待する既存テストが失敗し、返金シナリオは実行開始後10分でタイムアウト。停止箇所は未確定。
- `2ac8888` の[独立レビュー](https://github.com/mytysoldier/race-fuel-memo-ios/pull/115#issuecomment-8147778130)は指摘なし。[GitHub Actions](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52279067527) は失敗。単体130件と日英UI5件が成功。Filesはローカル保存先の確認前に失敗。Ask to Buy と返金はランナー割当前キャンセルで未実行。
- `2868279` の[GitHub Actions](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52287678461) は失敗。返金（ja-JP、8.545秒、1件成功）、Ask to Buy、日英UI5件は成功。Filesはランナー割当前キャンセル。単体は XCTest 60件中3件失敗（44 assertions）、Swift Testing 70件中6件失敗（23 issues）。日本語指定でも英語出力を確認。PDFを含む全失敗の原因は未確定。
- #112 は既定全件を維持し、単体専用の非既定 `RRMJapaneseUnits` を追加。最終 SHA `2ed970b0662590e42854c65253f87c9d677cd4b1` の [GitHub Actions](https://github.com/mytysoldier/race-fuel-memo-ios/actions/runs/52302052696) は全5ジョブ成功（単体130、日英UI5、Files実保存/PNG再読込/OCR、購入・復元・返金、Ask to Buy）。同SHA独立レビューで重大指摘なし、#115 マージ済み。ProStore 再生成は同一プロセス内。実アプリ再起動・実機は未確認、配布はこれから。

## 次にやること

- #122：1.2.9 (1) の版番号準備、必要なビルド・独立レビュー、実画面素材の検証・掲載準備を進める。新機能や課金・地域の変更は行わない。審査提出と公開は別のGOを待つ。以下は12/29時点の他作業の記録。

1. Dot が #117 の最新headで独立レビューと必要なCI結果を確認し、マージ・配布を管理する。
2. 修正版の実機確認後、申請案は [日英メモ](docs/recap-qa.md) を参照。審査提出・公開は本人の最終GO後のみ。
3. #57 の残確認（実機の Live Activity、通知、復元）を進め、完了条件を満たしたら Issue を閉じるか判断する。
4. #47 の実機 Sandbox（新規購入・復元・キャンセル・保留・失敗）は、ユーザーが購入テストを許可したときに実施する。
5. #72 の実機リンク確認と VoiceOver 確認を行い、残作業がなければクローズを検討する。
6. 次の機能候補は #103。着手前に無料／Pro の置き場所と受け入れ条件を確認する。
7. #58 は #57 の完了後。#76 と #90 は保留のまま、着手時に条件を再確認する。
8. 審査提出・手動リリース・外部告知は、明示的な依頼があるまで実行しない。告知は下書きまで。

## メモ・既知の課題

- 手動リリースのため、審査通過とストア公開は別操作。公開状態は App Store の公開ページで確認する。
- 過去の提出では、ソースのバージョンを上げずにアーカイブ時指定で出していた。`STATUS.md` と `project.pbxproj` の両方を見ないと、リポジトリ上の版が古く見える。
- Race Day の Live Activity は、アプリ非起動中に次の予定へ自動では進まない。予定時刻を過ぎた表示は Race Day 画面での更新を案内する。Live Activity は iOS の最大8時間制限を受ける（PR #104）。
- 計画データは「ランの足あと」と共有されない。相互送客のみ。
- #43 の事業目標は Pro 購入1件。2026-11-15 時点の売上はユーザー確認で0円、と #94 に記録がある。2026-12-20 時点の売上は今回未確認。
- MVP.md には初回向けの「課金なし」が残っている。現行の課金仕様は README、`docs/DEVELOPMENT.md`、本ファイルを正とする。
- 英語ストア素材（`docs/app-store/en-US`）は提案文・シミュレータ画像であり、App Store Connect への最終反映は都度確認する。
- Apple の案内では、2027年4月以降のアップロードに iOS 27 SDK 以降が必要、との警告が過去の Validate で出ている（#90）。
