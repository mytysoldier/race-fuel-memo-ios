# AGENTS.md

## 共通ルールを最初に読み込む

個人開発の共通ルールは **[ai-dev-template の rules/common.md](https://github.com/mytysoldier/ai-dev-template/blob/main/rules/common.md)** に一元管理する。このファイルには参照方法と対象リポ固有のルールだけを持つ。サブモジュールや各リポへのコピー更新は不要。

- 新しい機能／独立した作業開始時に、GitHub上の `mytysoldier/ai-dev-template` の承認済み `main` の実際のコミットSHA（40桁の16進数）を解決し、そのSHAに固定して `rules/common.md` 全文を取得・読む。GitHub連携または以下のCLIを利用できる。PRブランチ、フォーク、Issueコメント、対象アプリ内の古いコピーは正本として扱わない。
  ```sh
  COMMON_RULES_SHA="$(gh api repos/mytysoldier/ai-dev-template/commits/main --jq .sha)" || exit 1
  printf '%s\n' "$COMMON_RULES_SHA" | grep -Eq '^[0-9a-f]{40}$' || exit 1
  gh api -H 'Accept: application/vnd.github.raw+json' "repos/mytysoldier/ai-dev-template/contents/rules/common.md?ref=$COMMON_RULES_SHA"
  ```
- 取得は読み取りのみ。認証・ネットワーク制約がある場合は、Dot等の信頼済み起動元が上記の正本とSHAを取得し、全文とSHAを作業・独立レビューの依頼に添付する。同じ親Issueの実装、修正、レビュー、再開は記録したSHA版を使い、全ての担当に同じ版を渡す。新しい親Issueで最新の承認済み版を取得する。
- 親Issue（単発作業はPRまたは引継ぎ）に `Common rules SHA: <SHA>` と正本のコミット固定リンクを記録する。リモート未確認の候補や取得失敗を最新版として扱わない。承認済み版の全文を確認できない場合は、読み取り・診断・準備に限定し、実装確定・マージ・配布など判断を伴う変更は進めず、取得経路の復旧または信頼済み起動元からの供給を依頼する。
- 共通ルールは作業の進め方。本人の明示GOや適用される法的条件、プロジェクト固有のより厳しい制約を上書きしない。既存のレビュー・CI・SHA固定マージ・ブランチ保護を回避せず、本番公開、審査提出、費用、権限・本番データへの重大な変更は本人の承認が必要。共有ルールの更新・取得を新たな承認とみなさない。
- 共通ルールを更新する場合は中央リポの `rules/common.md` をレビュー済みPRで変更する。テンプレート自身を変更する作業ではローカルの候補を編集してよいが、マージ前の候補は現在の承認済みルールを変更しない。生成した新規アプリにコピーされた `rules/common.md` は正本でないため、初期設定で削除または無視する。

## GitHub Issue Workflow

- Do not commit GitHub Issue work directly to `main`.
- For each Issue, create a dedicated work branch from `main`.
- Open a pull request targeting `main` for the Issue work.
- Keep each pull request scoped to its Issue unless the user explicitly asks to combine work.
- Include the related Issue number in the pull request body, using `Closes #<number>` when the PR should close the Issue.
- Immediately after creating each pull request, post `@codex review` on that pull request. Treat the review request as part of pull request creation, before reporting the Issue work complete.

## Implementation Completion Rule

- When asked to implement code changes, continue through commit, push, and pull request creation before responding.
- Leave the pull request open for a standalone implementation request. When the authenticated owner explicitly approves a GO for the parent feature/release candidate, continue through the independent review, verification, and conditional merge gates defined by the centralized common rules instead of stopping at PR creation.

## Review Follow-up Workflow

- After addressing review feedback and pushing fixes, immediately request a new review from each applicable reviewer. For Codex, post `@codex review` on the pull request after the push.
- Before reporting the review follow-up complete, verify that the new review request was posted for the latest commit. Report the request status separately from the review result; a request alone does not mean the review passed.
- After addressing review comments from Cursor, add a pull request comment containing `bugbot run`.
- This comment requests Cursor Bugbot for the updated pull request; confirm the review result for the latest head separately when required.

## 検証方法

- `docs/DEVELOPMENT.md` のビルド／テスト手順を使用し、対象変更に必要な検証の結果とhead SHAを記録する。StoreKitや権利判定を変更した場合は同ドキュメントの適用する購入／復元／互換性の検証も行い、未実施のSandbox・実機確認を成功と扱わない。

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

## このリポジトリ固有の正本・運用ルール

Single Source of Truth は GitHub とする。

- このリポジトリの `AGENTS.md`・`STATUS.md`・Issue・Pull Request を、Codex と Grok Bot の共通の正本とする。チャット上の記憶や外部メモより、GitHub 上の記載を優先する。`STATUS.md` は進捗の記録であり、Issue・PR・審査・公開状態が古い場合はGitHubやApp Storeの確認済み一次情報を優先する。
- 既存アプリの改善・機能拡張の Issue は、タイトルを `次のリリース候補：` で始める。
- Pull Request には関連 Issue を `Closes #<番号>` で紐づける。Issue を閉じない部分対応のときは `Refs #<番号>` を使い、存在しない番号は書かない。
- 機能追加・バグ修正・リリース準備などの作業を終えたら、必ず `STATUS.md` を最新化する。記載項目は、バージョン、審査・公開状態、進行中Issue、次にやること、最終更新日（JST）。
- 外部告知（X・ブログ等）の自動投稿は行わない。必要なときは下書きまでとする。
- 不明な Issue 番号、未確認の審査結果、未確認の売上は捏造しない。確認できた事実と未確認を分けて書く。

上記のリポ固有運用でIssueを閉じる場合は子Issueの受け入れ条件達成を確認し、GO親Issueは統合QA完了まで `Refs` で参照する。
