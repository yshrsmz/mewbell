# Design

## Context

ポップオーバーの一覧は次の入れ子でできている（理由は proposal.md の Why）。

```
MenuBarContentView                 ← NotificationStore.feeds / repositories を読む
└ NotificationListView             ScrollView { VStack(spacing: 16) }、.frame(maxHeight: 480) + .fixedSize(vertical)
  └ AccountSectionView             VStack(spacing: 8): 見出し、取得の状態、操作の失敗、スレッド
    └ VStack(spacing: 10)          .padding(.leading, contentIndent)
      └ RepositoryGroupView        VStack(spacing: 2): 見出し + ForEach(group.threads) { ThreadRow }
        └ ThreadRow                Button + mask + overlay + onHover + contextMenu + RelativeTimeText(TimelineView)
```

- `ScrollView` の直下が普通の `VStack` なので、行はすべて作られる。`LazyVStack` に替えるだけでは足りず、遅延生成の単位は `LazyVStack` の直接の子（`ForEach` と `Group`、本体が複数の View を返す View は平らに展開される）になる。今の `AccountSectionView` と `RepositoryGroupView` はそれぞれ 1 つの `VStack` なので、1 つの子として丸ごと作られる。
- `ThreadRow` は `open`・`markRead`・`markDone` のクロージャを持つ。親の `body` が走るたびに新しいクロージャが作られ、SwiftUI のフィールドごとの比較では一致しないので、行の `body` は毎回評価される。
- 一覧の高さは「中身の高さ、ただし 480pt まで」で、`.fixedSize(horizontal: false, vertical: true)` で中身の高さを `ScrollView` の理想の高さとして使っている。
- 開閉のアニメーションの間はスクロールバーを隠す（`DisclosureAnimations`）。スクロールバーの分の幅は `ListScroller.contentWidthLimit` で決める（spec「スクロールバーによる一覧の幅」）。

## Goals / Non-Goals

**Goals:**

- 未読 500 件で、ポップオーバーを開くときに作る行を、見えている範囲（480pt の分）とその前後に抑える。
- ポーリング・詳細の取得・1 件の既読や Done で、値が変わっていない行の `body` を評価し直さない。
- 見た目（字下げ、間隔、ホバーの塗り、ボタンの位置）、操作、読み上げ、開閉のアニメーション、スクロールバーの分の幅を今と同じに保つ。

**Non-Goals:**

- `NotificationStore` の状態の持ち方（`feeds` を 1 つの辞書で持つこと）と、ポーリング・詳細の取得の頻度。View の側で比較を効かせれば、store を分ける必要は無いと見ている。計測で store の側が目立つときは、別の change にする。
- 表示する行の数を減らす（グループごとに N 件まで、「もっと見る」など）。spec の振る舞いが変わる。
- `List`（`NSTableView`）への置き換え（D1 の採らなかった案）。

## Decisions

### D1. 一覧を 1 つの `LazyVStack` に平らに並べる（A3・A9）

`NotificationListView` の `ScrollView` の中を `LazyVStack(alignment: .leading, spacing: 0)` にし、その直接の子を次の 3 種類の要素にする。

1. アカウントの区画の上の部分（見出し、取得の状態、操作の失敗、トークンの案内）。区画ごとに 1 つの要素。
2. リポジトリの見出し（今の `RepositoryGroupView` の見出しの部分）。
3. スレッドの行（`ThreadRow`）と、未読が無いときの「No unread notifications」。

- `ForEach(accounts) { 区画の上の部分; ForEach(groups) { 見出し; ForEach(threads) { 行 } } }` の入れ子の `ForEach` で書き、`LazyVStack` に平らに展開させる。リポジトリの見出しと行を並べる部分は、アカウントごとの View（`AccountThreadList`）にする。この View は本体を `VStack` で包まずに、見出しと行を 1 つずつ返す（包むとその下が 1 つの要素になり、遅延しない）。アカウントごとに分けるのは、折りたたみの状態（`AccountExpansion`）をアカウントごとに観測するため（A3。`NotificationListView` が全アカウントの開閉を読むと、1 つの開閉で一覧全体の `body` が走る）。
- 間隔は `spacing: 0` にし、今の `VStack` の間隔（アカウント間 16、区画の中 8、グループ間 10、グループの中 2）を、各要素の上の余白で再現する。余白は要素を並べる側が付け、要素の View は兄弟の位置（最初かどうか）を知らない。アカウントの間は `NotificationListView` が、区画の中（最初の見出しの前は 8、見出しの間は 10、行の前は 2）は `AccountThreadList` が決める。字下げ（`ListLayout.contentIndent`）もリポジトリの見出しと行に並べる側で付ける。寸法は `ListLayout` に足す（A9。役割でまとめる）。
- 区画の上の部分は `AccountSectionHeader`（見出し、取得の状態、操作の失敗、トークンの案内を 1 つの `VStack` に入れた 1 つの要素）、リポジトリの見出しは `RepositoryHeadingView` にする。今の `AccountSectionView` と `RepositoryGroupView` は無くす。「No unread notifications」は一覧の中身なので `AccountThreadList` が出す。
- アカウントの見出し（`AccountHeadingView`）と `AccountThreadList` は、どちらも開閉の状態（`AccountDisclosure`）を使うので、`AccountStatus`・`FeedState`・`AccountExpansion` から作る `AccountDisclosure.init` を足し、それぞれの中で作る（`NotificationListView` で作ると、全アカウントの開閉を読むことになる）。
- 要素の ID は、アカウントの ID・リポジトリ名・スレッドの ID から作る（アカウントをまたいで同じスレッドの ID やリポジトリ名があり得るので、アカウントの ID を含める）。`ForEach` の入れ子では、外側の ID の下に内側の ID が付くので、`ForEach` の `id` は今のまま（`AccountStatus.id`、`RepositoryGroup.id`、`NotificationThread.id`）でよい。
- 採らなかった案:
  - `AccountSectionView` の中の `VStack` だけを `LazyVStack` にする: 入れ子の `LazyVStack` は外側の `VStack` から全体の高さを求められ、結局すべて作る。
  - `List` にする: 行の塗り・ホバー・区切り線・余白が `NSTableView` の流儀になり、`HoverHighlightButtonStyle`（A16）や、ボタンの位置とスクロールバーの分の幅の要件（spec「スクロールバーによる一覧の幅」）を作り直すことになる。
  - 平らな配列（`[ListItem]` の enum）を store か View で作って 1 つの `ForEach` で回す: 入れ子の `ForEach` で同じ遅延生成になるので、型を足す理由が無い（A9）。
  - 区画とグループの View が `isFirst` を受け取り、自分の上の余白を決める: 要素が兄弟の中での位置という外側の様子を知ることになる。遅延生成と描き直しの回数は今の形と同じ。
  - `NotificationListView` が入れ子の `ForEach` をすべて持つ: 全アカウントの折りたたみの状態を 1 つの View で読み、A3 の観測の粒度から外れる。

### D2. 行とリポジトリの見出しを値で比べる（A4・A9）

`ThreadRow` を `Equatable` にし、表示に使う値（`thread`。`details` を含む）だけを比べる。操作のクロージャは比べない。並べる側で `.equatable()` を付け、値が同じなら `body` を評価しない。リポジトリの見出し（`RepositoryHeadingView`）も同じく、グループ（`RepositoryGroup`。リポジトリ名とスレッド。Done の確認を取り消す `ConfirmingButton.target` はスレッドの ID の並び）とアカウントの ID で比べる。

- クロージャを比べなくてよいのは、どの行のクロージャも「`ThreadListActions` の同じ操作を、その行のスレッドとアカウントで呼ぶ」もので、スレッドとアカウントが同じなら振る舞いも同じだから。`ThreadListActions` の中身は `MenuBarContentView` が `NotificationStore` の同じインスタンスへの呼び出しとして作り、入れ替わらない。
- 折りたたみの状態（`AccountExpansion`）は `@Observable` で、読む View は Observation で描き直されるので、比べる値に入れない。
- ホバーと確認の状態は各 View の `@State` のままにする（A3）。
- 操作をクロージャで受け取る形（A4）は変えない。
- 採らなかった案:
  - 操作を `@Environment` で渡し、行はクロージャを持たない: A4 は下位の View が値とクロージャを引数で受け取る形を決めていて、どの操作が起きるかが引数で読めなくなる。
  - `ThreadListActions` を参照型にして同一性で比べる: 行ごとのクロージャ（`{ actions.open(thread, account) }`）は残るので、行の比較は結局クロージャを除いて書くことになる。

### D3. 行ごとの重い処理は、計測してから減らす（A9）

`LazyVStack` にすると、`TimelineView`（`RelativeTimeText`）と `mask` を持つ行は見えている分だけになる。行の処理を変えると、相対時刻の更新の仕方（spec の更新日時の表示）や、ホバーのボタンの下で件名を消す見た目（`HoverActionButtons.titleFade`）を確かめ直すことになるので、D1・D2 の後に計測し、まだ目立つときだけ次を行う。

- 相対時刻: 一覧に 1 つの時計（`TimelineView` を一覧の上に 1 つ）を置き、行には今の時刻を値で渡す。D2 の比較に時刻を含めるので、30 秒ごとに描き直すのは作られている行だけになる。
- `mask`: ホバーしていない行では、マスクの形を空にして `compositingGroup` を外す。View の構造（`if` で modifier を付け外す）は変えず、ホバーで行の ID が変わらないようにする。

計測で目立たなければ、この 2 つは行わず、tasks.md のタスクを「不要」として閉じる。

### D4. 一覧の形を `docs/architecture.md` に足す（A3 に書き足す）

一覧に要素を足す change（新しい種類の行や見出し）では、同じ問い（遅延生成の単位、値での比較）が出る。A3 の「観測の粒度は読む View の粒度に合わせる」に、「件数が増える一覧は 1 つの `LazyVStack` の直接の子として並べ、並ぶ View は表示に使う値で比べる」を書き足す。手順はスキル `update-architecture-doc` に従う。

### D5. スレッドと actor の境界（A2）

変更はすべて `UI/` の View の中で、`@MainActor` の上で動く。`NotificationStore`・`AccountPoller`・`GitHubAPIClient` と actor の境界は変えない。ネットワークと gh サブプロセスには触れないので、テストでの差し替えも今のまま。

## Risks / Trade-offs

- [`LazyVStack` の理想の高さが、作っていない行の分を見積もりで返し、ポップオーバーの高さが今と違う・開いた後に揺れる] → 中身が 480pt を超えるときは 480pt に切られるので、揺れるのは 480pt 近くの件数のとき。手元で 1 件・数件・480pt 前後・500 件で開いて確かめる。揺れるときは、中身の高さを `onGeometryChange` で測って `frame(height:)` にする形を検討する。
- [開閉のアニメーションで、`LazyVStack` の子の出し入れの見た目が変わる] → 今と同じ `.snappy(duration: 0.2)` で、行が上から畳まれるかを手元で確かめる。
- [画面の外に出た行とリポジトリの見出しの `@State`（ホバー、Done の確認）が、作り直しで消える] → ホバーは画面の外では意味が無い。Done の確認の表示が、スクロールで見えなくなって戻ると消えるのは、取り消しと同じで安全側なので受け入れる。
- [値での比較で、表示に使う値を比べ忘れると、行が古いまま残る] → 比べる値は `thread`（見出しは `group` とアカウントの ID）の全体にし、フィールドを選んで比べない。比べ方を単体テストで確かめる（詳細が付いたスレッドは別の値になること）。
- [計測していない推定で進める] → 最初のタスクで今の形を計測し、推定と違えば tasks.md を直してから進める。計測は、`NSHostingView` に一覧を載せて `ThreadRow` の `body` が評価された回数を数える、コミットしない一時的なテストで行う（Instruments で測るには起動したアプリに 500 件を入れる仕組みが要り、この change の範囲を超えるため）。ポップオーバーを開いてから描き終わるまでの時間は測らない。

## セキュリティ

- トークンの流れ（取得・保持・送信・破棄）は変えない。この change は View の並べ方と比較だけで、トークン・gh サブプロセス・ネットワーク・URL を開く処理に触れない。
- 行のクリックで開く URL は、今と同じく `ThreadListActions.open` から `NotificationStore.open` の検査（`ThreadWebURL`）を通る。
- 計測用のプレビューのデータには、トークンも本物の形式の値も入れない。
