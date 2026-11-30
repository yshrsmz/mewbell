# Tasks

## 1. 計測の土台

- [ ] 1.1 `NotificationListView.swift` に、2 アカウント・計 500 件（リポジトリ 30 ほど、件名の長さと詳細の有無を混ぜる）の未読を持つプレビュー「500 unread」を足す。データはダミーの値だけにし、トークンや本物の形式の値を入れない。Xcode のプレビューで一覧が出ることを確かめる。
- [ ] 1.2 今の形（main）で、Debug ビルドに 500 件を出した状態を Instruments の SwiftUI テンプレートで計測する（ポップオーバーを開く、1 件を Done にする、リポジトリを開閉する、ポーリングの更新を 1 回受ける）。`body` の評価回数と、ポップオーバーを開いてから描き終わるまでの時間を、PR 本文に書く。推定（proposal.md の Why）と違えば、先に design.md と tasks.md を直す。

## 2. 遅延生成（D1）

- [ ] 2.1 `AccountSectionView` を、区画の上の部分（見出し、取得の状態、操作の失敗、トークンの案内、未読が無いことの表示）だけを `VStack` で包まずに返す View に縮める。`RepositoryGroupView` を、リポジトリの見出しだけの View に縮める。名前を役割に合わせて改める。既存のプレビューが表示できることを確かめる。
- [ ] 2.2 `NotificationListView` の `ScrollView` の中を `LazyVStack(alignment: .leading, spacing: 0)` と入れ子の `ForEach` にし、アカウントの区画の上の部分・リポジトリの見出し・スレッドの行を直接の子として並べる。今の間隔（16・8・10・2）と字下げを要素の上の余白と `ListLayout` の値で再現する。プレビュー「Notifications」「Collapsed」「Empty and loading」「Truncated」を main のスクリーンショットと並べ、位置が変わらないことを確かめる。
- [ ] 2.3 手元で、1 件・数件・480pt 前後・500 件でポップオーバーを開き、高さが今と同じで、開いた後に揺れないことを確かめる。揺れるときは design.md の Risks の対処を行い、design.md に今の形として書く。
- [ ] 2.4 手元で、アカウントとリポジトリの開閉のアニメーション、開閉の間のスクロールバーの隠し方、スクロールバーの分の幅（spec「スクロールバーによる一覧の幅」の Scenario。「常に」の表示で Done して一覧が収まる場合を含む）、行と見出しのホバーのボタン、コンテキストメニュー、VoiceOver での行と見出しの操作が今と同じことを確かめる。

## 3. 値での比較（D2）

- [ ] 3.1 `ThreadRow` を `Equatable` にし、`thread` だけを比べる（クロージャは比べない）。並べる側で `.equatable()` を付ける。テスト: 同じスレッドで別のクロージャの行が等しいこと、詳細（`details`）が付いたスレッドの行が等しくないことを確かめる（比べ忘れで行が古いまま残る不具合を拾う。T1・T3）。
- [ ] 3.2 リポジトリの見出しを `Equatable` にし、グループ（リポジトリ名とスレッド）とアカウントの ID を比べる。並べる側で `.equatable()` を付ける。テスト: スレッドが入れ替わったグループの見出しが等しくないこと（Done の確認の取り消しに要る）を確かめる。
- [ ] 3.3 Instruments で 1.2 と同じ操作を計測し、1 件の Done とポーリングの更新で、値の変わらない行の `body` が評価されないことを確かめる。結果を PR 本文に書く。

## 4. 行の処理（D3、計測の結果しだい）

- [ ] 4.1 3.3 の計測で、行の `TimelineView` と `mask` がまだ目立つかを判断し、判断と数値を PR 本文に書く。目立たなければ 4.2 と 4.3 を「不要」と書いて閉じる。
- [ ] 4.2 （目立つとき）相対時刻を一覧に 1 つの時計にまとめ、行には今の時刻を値で渡す（比較に含める）。手元でポップオーバーを開いたまま 1 分待ち、相対時刻が進むことを確かめる。
- [ ] 4.3 （目立つとき）ホバーしていない行のマスクの形を空にし、View の構造は変えない。手元でホバーのボタンの下の件名の消え方が今と同じことを確かめる。

## 5. 文書（D4）

- [ ] 5.1 スキル `update-architecture-doc` の手順で、`docs/architecture.md` の A3 に一覧の形（`LazyVStack` の直接の子として並べ、並ぶ View は表示に使う値で比べる）を書き足し、根拠に `update-thread-list-rendering D1・D2` を足す。`bash scripts/check-architecture.sh` が通ることを確かめる。

## 6. 確認

- [ ] 6.1 `xcodebuild -project Mewbell.xcodeproj -scheme Mewbell test`、`bash scripts/lint.sh`、`MEWBELL_WARNINGS_AS_ERRORS=YES` の Debug と Release のビルド、`pnpm exec openspec validate --all --strict` が通ることを確かめる。`bash scripts/run.sh` で起動し、本物のアカウントでポップオーバーを開いて、一覧の表示・開く・既読・Done・開閉が今と同じことを確かめる。

## 7. レビュー

- [ ] 7.1 別コンテキストの opus サブエージェントで `simplify` を実行する。変更を確かめてから取り込む。
- [ ] 7.2 別コンテキストの opus サブエージェントで `code-review` を effort medium で実行する。指摘ごとに直すか直さないかを決め、直さないものは理由を PR 本文に書く。直した量が多いときは 7.2 をもう一度新しいサブエージェントで行う。

## Workflow follow-up

- レビューを終えたら `/openspec-archive-change update-thread-list-rendering` で archive し、PR を ready にする。
