# Repository Instructions

## GitHub Issue Workflow

- Do not commit GitHub Issue work directly to `main`.
- For each Issue, create a dedicated work branch from `main`.
- Open a pull request targeting `main` for the Issue work.
- Keep each pull request scoped to its Issue unless the user explicitly asks to combine work.
- Include the related Issue number in the pull request body, using `Closes #<number>` when the PR should close the Issue.
- Immediately after creating each pull request, post `@codex review` on that pull request. Treat the review request as part of pull request creation, before reporting the Issue work complete.

## Implementation Completion Rule

- When asked to implement code changes, continue through commit, push, and pull request creation before responding.
- Leave the pull request open when reporting back to the user.

## Review Follow-up Workflow

- After addressing review feedback and pushing fixes, immediately request a new review from each applicable reviewer. For Codex, post `@codex review` on the pull request after the push.
- Before reporting the review follow-up complete, verify that the new review request was posted for the latest commit. Report the request status separately from the review result; a request alone does not mean the review passed.
- After addressing review comments from Cursor, add a pull request comment containing `bugbot run`.
- This comment starts Cursor Bugbot for the updated pull request.

## アプリ概要・課金構成・リリース方針

- アプリ名: **Running Race Mate**（iOS / iPadOS。表示名は Running Race Mate。リポジトリは `mytysoldier/race-fuel-memo-ios`）。
- 目的: マラソンなどのレース前に、レースプラン、通過タイム、補給タイミング、持ち物、メモ、ローカル通知を1つの計画として管理する。
- 公開URL: https://apps.apple.com/jp/app/running-race-mate/id6790132508
- 課金: 無料＋買い切り Pro（StoreKit 2、非消耗型）。日本の表示価格は ¥600。商品IDは `com.mytysoldier.RaceFuelMemo.pro`。販売地域は175の国と地域。
- 無料で使える範囲: レースの作成・保存・履歴、基本編集、基本のペース・固定区間の通過計算、標準チェックリスト。保存済み詳細データの閲覧とチェック状態の変更も無料。
- Pro: 詳細な地点・ペース・補給、チェックリスト拡張、計画の複製・再利用、Race Card出力、準備状況、Race Day など。価格はアプリ内では `Product.displayPrice` を使う。
- データは端末内保存。独自サーバー、ログイン、広告、解析SDKは使わない。購入処理は Apple の StoreKit を使う。
- リリース運用: App Store Connect は**手動リリース**。審査通過後も、公開操作をするまでストアには出ない。審査提出・公開は、明示的な依頼があるときに限る。
- 姉妹アプリ: 走行中の補給通知は「ランの足あと」（`mytysoldier/race-fuel-timer`）が担当する。本アプリは計画、姉妹アプリは走行中通知。相互に送客する。計画データの連携はない。通知時刻は姉妹アプリ側で別途設定する。
- 進捗の正本は `STATUS.md`。バージョン、審査・公開状態、進行中Issue、次にやることをここに書く。

## Codex / Grok Bot 共通運用ルール

Single Source of Truth は GitHub とする。

- このリポジトリの `AGENTS.md`・`STATUS.md`・Issue・Pull Request を、Codex と Grok Bot の共通の正本とする。チャット上の記憶や外部メモより、GitHub 上の記載を優先する。
- 既存アプリの改善・機能拡張の Issue は、タイトルを `次のリリース候補：` で始める。
- Pull Request には関連 Issue を `Closes #<番号>` で紐づける。Issue を閉じない部分対応のときは `Refs #<番号>` を使い、存在しない番号は書かない。
- 機能追加・バグ修正・リリース準備などの作業を終えたら、必ず `STATUS.md` を最新化する。記載項目は、バージョン、審査・公開状態、進行中Issue、次にやること、最終更新日（JST）。
- 外部告知（X・ブログ等）の自動投稿は行わない。必要なときは下書きまでとする。
- 不明な Issue 番号、未確認の審査結果、未確認の売上は捏造しない。確認できた事実と未確認を分けて書く。
