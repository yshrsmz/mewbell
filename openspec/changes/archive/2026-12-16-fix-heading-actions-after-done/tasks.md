# Tasks

## 1. 見出しのボタンの置き方

- [x] 1.1 `Mewbell/UI/HoverActionButtons.swift` の `headingActions` を、ボタンを `isShown` のときだけ `overlay` に置き、幅は `.hidden()` と `.accessibilityHidden(true)` を付けた複製を `background` に置いて測る形にする（design D1）
- [ ] 1.2 `#Preview("Repository actions")` と、アカウントの見出しのプレビューで、ホバー中・確認の表示中の見た目が変わっていないことを確かめる

## 2. テストと lint

- [x] 2.1 `xcodebuild -project Mewbell.xcodeproj -scheme Mewbell test` を回し、通ることを確かめる 結果: 472 tests in 105 suites が通った
- [x] 2.2 `bash scripts/lint.sh` が通ることを確かめる

## 3. 手元での確認（spec の Scenario ごと。T7）

- [x] 3.1 偽のデータの調査用ビルドのポップオーバーで、カーソルを動かさずにリポジトリの「Done にする」を 2 回ずつ押し、5 つのリポジトリを続けて Done にできること、折りたたみが起きないことを確かめる（ユーザーにも同じ手順で確かめてもらった）
- [ ] 3.2 `bash scripts/run.sh` で起動し、本物の一覧で 3.1 と同じ手順を確かめる。「既読にする」でも、繰り上がった見出しの「既読にする」をマウスを動かさずに押せることを確かめる
- [ ] 3.3 リポジトリとアカウントの見出しに初めてマウスを載せたとき、見出しの中身（リポジトリ名、ユーザー名、件数）がボタンに 1 フレームも重ならないことを確かめる
- [ ] 3.4 ボタンを出していないときに、見出しの右端の空いたところを押すと折りたたまれること、確認の表示のままマウスを外しても確認の表示が残ることを確かめる
- [ ] 3.5 VoiceOver で、マウスを載せていない見出しのボタンが読み上げられないこと、見出しの操作（Mark all as done など）で確認の表示になることを確かめる

## 4. 仕上げ

- [ ] 4.1 `xcodebuild -project Mewbell.xcodeproj -scheme Mewbell -configuration Debug MEWBELL_WARNINGS_AS_ERRORS=YES build` と同じ Release のビルドが通り、`xcodebuild -project Mewbell.xcodeproj -scheme Mewbell test` が通り、手元で起動して 3 の確認を終えたことを確かめる

## 5. レビュー（.claude/rules/review-process.md）

- [x] 5.1 別コンテキストの opus サブエージェント（`general-purpose`）で `simplify` を実行し、入った変更を確かめる 結果: 指摘 0 件、変更なし
- [x] 5.2 別の opus サブエージェントで `code-review` を effort `medium` で実行し、指摘ごとに直す・直さない（理由）を決めて対応する。ロジックの変更を含む修正が多いときは、もう一度 `code-review` を新しいサブエージェントで回す 結果: 指摘 0 件
- [ ] 5.3 PR 本文の Test plan に、simplify と code-review をサブエージェントで実行したこと、指摘の件数と対応を書く
