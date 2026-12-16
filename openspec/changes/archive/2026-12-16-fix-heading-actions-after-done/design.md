# Design

## Context

リポジトリの見出し（`RepositoryHeadingView`）とアカウントの見出し（`AccountHeadingView`）は、開閉のボタン（`DisclosureButton`）の上に、操作のボタンの並び（`HoverActionButtons`）を `headingActions` で重ねている。今の `headingActions` は、ボタンの並びを常に置いて幅を `onGeometryChange` で測り、出さない間は `opacity(0)`・`allowsHitTesting(false)`・`accessibilityHidden(true)` にしている。常に置くのは、出してから測ると、最初のホバーの 1 フレームだけ見出しの中身がボタンに重なるため（update-account-heading-actions の判断）。

スレッドの行（`ThreadRow`）は、`if isHovering` でボタンを出すときだけ置いている。Done で行が繰り上がっても、次の行のボタンを続けて押せることを、fix-list-width-with-scrollbar の手元の確認で見ている。

調査用ビルド（偽のデータを出し、ホバー・クリック・見出しの位置をログに書く。コミットしない）で次を確かめた。

- ポップオーバー（`MenuBarExtra` のウィンドウ）では、リポジトリの Done の後にカーソルの下へ繰り上がった見出しで、`onHover` が `true` になり、ボタンも出ているのに、ボタンの範囲の中のクリックが開閉のボタンに届く
- 普通の `NSWindow` に同じ一覧を出すと、同じ手順でもボタンに届く
- `headingActions` をボタンを出すときだけ置く形にすると、ポップオーバーでもボタンに届く（カーソルを動かさずに 5 つのリポジトリを続けて Done にできた）

`allowsHitTesting` を切り替えたときに、ポップオーバーのウィンドウでクリックの当たり先が更新されない理由は、SwiftUI の内部のことで確かめられていない。行と同じく、出すときだけ置く形にそろえる。

## Goals / Non-Goals

**Goals:**

- spec の「一覧が詰まった後の見出しのボタン」を満たす
- 最初のホバーで見出しの中身がボタンに重ならないこと（今の振る舞い）を保つ

**Non-Goals:**

- ボタンの見た目・並び・確認の表示・コンテキストメニュー・VoiceOver の操作は変えない
- スレッドの行は変えない（すでに出すときだけ置いている）

## Decisions

### D1. ボタンは出すときだけ置き、幅は見えない複製で測る（A9）

`headingActions` は、`overlay` の中で `if isShown` のときだけ `HoverActionButtons` を置く。幅は、同じボタンの並びを `background(alignment: .trailing)` に置き、`.hidden()` と `.accessibilityHidden(true)` を付けて測る。`.hidden()` の View は描かれず、クリックも受けない。複製は常に置くので、最初のホバーの前から幅が分かり、今と同じく 1 フレームの重なりが起きない。

確認の表示の間は、確認の状態（`ConfirmingButton` の `confirming` の Binding）を本物と複製が同じ値で読むので、複製の幅も確認の文の幅になる。複製の中の `ConfirmingButton` も 5 秒の待ちと `onChange` を持つが、どちらも同じ Binding を `false` に戻すだけなので、重なっても振る舞いは変わらない。複製は見出しと一緒に置かれ・外されるので、複製の `onDisappear` は今の常に置いたボタンの `onDisappear` と同じときに呼ばれる。

ボタンの出し消しの条件（`isShown`）と、見出しの中身をボタンの幅の手前で省略する仕組み（`trailingInset`）は変えない。見出しとスレッドの行で、ボタンを「出すときだけ置く」形がそろう（A9 の「役割でまとめる」の兄弟の箇所の対称性）。

代替案:

- 確認の文をボタンの横に出し、✓ の位置を固定する: クリックが届かない原因（押す位置のずれ）ではなかったので採らない
- Done の後、マウスを動かすまでクリックを無視する: 原因を直さず、押しても何も起きないように見えるので採らない
- `allowsHitTesting` をやめ、常に押せるようにする: 見えないボタンが押せてしまうので採らない

## Risks / Trade-offs

- [ボタンの並びを 2 つ作るので、見出しごとに View が増える] → 見えている見出しの分だけで（一覧は `LazyVStack`）、ボタンは 2〜3 個なので影響は小さい
- [ポップオーバーでだけ起きる理由が分かっていないので、別の形で再発するかもしれない] → 手元の確認で、リポジトリとアカウントの見出しの両方を、ポップオーバーで確かめる

## セキュリティ

トークン、gh サブプロセス、ネットワーク、URL を開く処理のいずれにも触れない。View の配置だけを変え、ボタンが呼ぶ操作（既読・Done・Web の通知一覧を開く）は変えないので、`.claude/rules/security.md` の項目に新たに当てはまるものはない。
