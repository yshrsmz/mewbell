# Design

## Context

- プロジェクトのビルド設定は `MACOSX_DEPLOYMENT_TARGET = 26.0` で、`ARCHS` を書いていない。Xcode 27.2 の既定（`ARCHS_STANDARD`）は `arm64 x86_64` なので、Release は universal binary になる。Debug は `ONLY_ACTIVE_ARCH = YES` なので、手元の Mac のアーキテクチャだけを作る。
- 配布物の検査（`scripts/lib/verify-app.sh`）は、`lipo -archs` の結果に `VERIFY_APP_REQUIRED_ARCHS=(arm64 x86_64)` の両方があることを確かめる。そのテスト（`scripts/tests/verify-app-test.sh`）は、`clang -arch arm64 -arch x86_64` の universal と `arm64` だけの実行ファイルを作り、後者が落ちることを確かめている。
- Homebrew Cask の雛形（`packaging/homebrew/mewbell.rb.template`）は `depends_on macos: :tahoe`（macOS 26）。homebrew-tap の `Casks/mewbell.rb` は、リリースのたびにこの雛形から作り直される。今の Homebrew は macOS 27 を `:golden_gate` で表す（`Library/Homebrew/macos_version.rb`）。
- 対応 OS の記述は README.md、CLAUDE.md、SETUP.md、`openspec/config.yaml` の context にある。コードには `#available(macOS …)` のような OS の版での分岐は無い。

## Goals / Non-Goals

**Goals:**

- Release の配布物を、macOS 27 以上・`arm64` だけのビルドにする。
- 配布物の検査とそのテストを、`arm64` だけを求める形にする。
- Homebrew で macOS 26 以下の Mac に入らないようにする。

**Non-Goals:**

- macOS 27 の新しい API を使う、または macOS 26 のための回避策を消すこと。コードに該当する分岐は無いので、この change ではコードを変えない。
- 0.7.2 までの版の配布物や、homebrew-tap の `Casks/mewbell.rb` を手で直すこと。tap の Cask は次のリリースで雛形から作り直される。

## Decisions

### D1. 下限と `ARCHS` はプロジェクトのビルド設定で決める（原則の対象外: ビルド設定。外部依存は足さない（A13））

`project.xcproj` のプロジェクトのビルド設定で、`MACOSX_DEPLOYMENT_TARGET` を `27.0` にし、`ARCHS` を `arm64` にする。ターゲットごとではなくプロジェクトに置き、アプリとテストのターゲットで同じにする。

- `ARCHS` を書かないと、macOS 27 を下限にしても Xcode 27.2 の既定は `arm64 x86_64` のままで、動かない `x86_64` の分までビルドされる。
- 採らなかった案: `ARCHS` を Release だけに書く。Debug は `ONLY_ACTIVE_ARCH = YES` で影響が無いので、構成ごとに分ける理由が無い。

### D2. 検査は `arm64` を含むことだけを求める（原則の対象外: 配布のスクリプト。テストは T1）

`VERIFY_APP_REQUIRED_ARCHS` を `(arm64)` にする。`x86_64` を含むことは失敗にしない。

- 求めるのは「対応する Mac で動くこと」で、余分なアーキテクチャは動作を妨げない。`x86_64` を含まないことまで求めると、検査の目的（壊れた配布物を出さない）を超える。
- テストは、universal の実行ファイルを作る代わりに `arm64` だけの実行ファイルで通ること、`x86_64` だけの実行ファイルで `arm64` が無いことを表示して落ちることを確かめる（T1。落ちる場合の確かめを残す）。

### D3. Cask は `depends_on macos: :golden_gate` にする（原則の対象外: 配布の設定）

雛形の `depends_on macos:` を `:golden_gate` にする。`depends_on arch: :arm64` は足さない。macOS 27 は Apple シリコンだけで動くので、`macos` の条件だけで Intel Mac も除かれる。

- 書き方は spec のとおり `:golden_gate`（`">= :golden_gate"` ではない）。tap の CI（`brew audit --cask`）は次のリリースの tap の PR で確かめる。

### D4. 文書の対応 OS をそろえる（原則の対象外: 文書）

README.md（動作環境と冒頭）、CLAUDE.md（対応 OS）、SETUP.md（M0 の Deployment target）、`openspec/config.yaml` の context（`macOS 26+`）を macOS 27 にする。README には、macOS 26 と Intel Mac では 0.7.2 までの版を使うことを書く。`docs/architecture.md` には対応 OS とアーキテクチャの記述が無いので変えない。

### D5. スレッドと actor の境界、テストでの差し替え（A2）

アプリのコードを変えないので、actor と `@MainActor` の境界、ネットワークと gh サブプロセスの差し替えはどれも変わらない。

## Risks / Trade-offs

- [macOS 26 と Intel Mac の利用者が更新できなくなる] → BREAKING として Release Notes（release-please の changelog）と README に書く。それまでの版は動き続ける。
- [Homebrew の `:golden_gate` の扱いが tap の CI でしか確かめられない] → 次のリリースの tap の PR で `brew audit --cask` と `brew style` が通ることを確かめる。通らなければ雛形を直して出し直す。
- [GitHub のランナーの OS で検査やテストが動くか] → リリースのビルドは `xcode-27` のランナー（macOS 27）で動くので、下限を 27 にしてもテストのホストは起動できる。

## セキュリティ

- トークンの流れ（`gh auth token` で取得し、actor の中にだけ持ち、リクエストごとに付け、アカウントの削除・無効化・終了で捨てる）は変えない。この change はビルド設定・配布物の検査・Cask の雛形・文書だけを変える。
- `.claude/rules/security.md` の「アプリとビルドの設定」: Hardened Runtime と entitlement の検査はそのまま残る。緩める entitlement と ATS の例外は足さない。
- 「依存とサプライチェーン」: 外部依存と GitHub Actions は変えない。
- トークン・gh サブプロセス・ネットワーク・URL を開く処理には触れないので、ほかの項目は該当しない。
