# Proposal

## Why

未読が 500 件ほど（一覧を打ち切る上限 `GitHubAPIClient.threadLimit`）あると、ポップオーバーを開くのも、開いた後の操作（既読・Done、開閉、ホバー）への反応も遅くなる。コードを読むと、原因は次の 2 つと見ている。

- 一覧（`NotificationListView`）は `ScrollView` の中に普通の `VStack` を入れ子にしているので、見えていない行も含めて 500 行の `ThreadRow` を開くたびに作り、レイアウトする。行ごとに `TimelineView`、`mask`（`compositingGroup` の合成）、`contextMenu`、ホバーの追跡、アクセシビリティの操作を持つので、1 行あたりも軽くない。
- `MenuBarContentView` が `NotificationStore.feeds` を読むので、ポーリングごと（取得の時刻や Diagnostics の値が変わる）、詳細の取得ごと、既読・Done を 1 件押すごとに一覧全体の `body` が走る。`ThreadRow` には毎回作り直すクロージャを渡しているので、SwiftUI は中身が同じ行も飛ばせず、500 行すべての `body` を評価し直す。

計測はまだで、上はコードからの推定である。実装の最初に計測し、効果も同じ方法で確かめる（方法は design.md の Risks）。

## What Changes

- 一覧を、`ScrollView` の中の 1 つの `LazyVStack` に、アカウントの見出しと状態の表示・リポジトリの見出し・スレッドの行を平らに並べる形にする。見えている範囲の行だけを作る。字下げと間隔は今と同じに見せる。
- スレッドの行とリポジトリの見出しを、表示に使う値（スレッド、アカウント、件数など）だけで比べられる形にし、値が変わらない行の `body` を評価し直さないようにする。操作は今と同じくクロージャで受け取る（A4）。
- 行ごとの重い処理（相対時刻の `TimelineView`、ホバーしていないときの `mask` の合成）は、遅延生成の後に計測し、まだ目立つときだけ減らす。
- 計測用に、500 件の未読を持つプレビューを足す。

見た目と振る舞い（`openspec/specs/ui/spec.md` の要件）は変えない。

## Capabilities

### New Capabilities

なし。

### Modified Capabilities

なし。描画の仕組みだけの変更で、spec の要件は変えない（`.openspec.yaml` に `skip_specs: true` を設定）。

## Impact

- マイルストーン: 特定のマイルストーンには属さない保守の change（M4 の一覧の UI の性能の改善）。
- 変更するもの: `Mewbell/UI/` の `NotificationListView.swift`、`AccountSectionView.swift`（`AccountSection.swift` に改名）、`RepositoryGroupView.swift`（`RepositoryHeadingView.swift` に改名）、`ThreadRow.swift`、`ListLayout.swift`。テストは `MewbellTests/` に、行と見出しの比べ方のテストを足す。`docs/architecture.md` に、一覧の描画の形（遅延生成と値での比較）を原則として足すかを design で決める。
- トークン・gh サブプロセス・ネットワーク・URL を開く処理: 触れない。開く操作は今の `ThreadListActions.open` をそのまま呼ぶ。
- トークンの永続化に関わる変更は無い。
- 外部依存は足さない。
