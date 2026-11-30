# Proposal

## Why

対応 OS の下限は macOS 26 で、macOS 26 は Intel Mac が入れられる最後の版なので、配布物は `arm64` と `x86_64` の universal binary にしている。Intel Mac を対象から外すことにしたので、下限を Apple シリコン専用の macOS 27 に上げ、`x86_64` のビルドと検査をやめる。下限を上げずに `x86_64` だけを外すと、macOS 26 の Intel Mac に入れられるのに起動できない配布物になる。

## What Changes

- **BREAKING** 対応 OS の下限を macOS 26 から macOS 27 に上げる（`MACOSX_DEPLOYMENT_TARGET` を `27.0` にする）。macOS 26 の Mac では起動できなくなる
- **BREAKING** 配布物を `arm64` だけのビルドにする（`ARCHS` を `arm64` にする）。Intel Mac では動かない
- 配布物の検査は、実行ファイルが `arm64` を含むことを確かめる（`x86_64` を求めない）
- Homebrew Cask の `depends_on macos:` を `:golden_gate`（macOS 27。今の Homebrew の書き方）にする
- README、CLAUDE.md、SETUP.md、`openspec/config.yaml` の対応 OS の記述を macOS 27 にそろえる

## Capabilities

### New Capabilities

なし。

### Modified Capabilities

- `distribution`: 配布物の検査で実行ファイルに求めるアーキテクチャを `arm64` だけにする。Homebrew Cask の `depends_on macos:` を macOS 27 にし、Cask の Scenario の Mac を macOS 27 にする

## Impact

- マイルストーン: M5（配布）の保守。特定のマイルストーンの機能追加ではない
- 変更するもの: `Mewbell.xcodeproj/project.xcproj`（ビルド設定）、`scripts/lib/verify-app.sh` と `scripts/tests/verify-app-test.sh`、`packaging/homebrew/mewbell.rb.template`、README.md、CLAUDE.md、SETUP.md、`openspec/config.yaml`
- homebrew-tap の `Casks/mewbell.rb` は、次のリリースで雛形から作り直されて追従する。tap の側は手で直さない
- 利用者への影響: macOS 26 の Mac と Intel Mac では、この change を含む版に更新できない。それまでの版（0.7.2 まで）はそのまま動く。README に下限が変わったことを書く
- トークン・gh サブプロセス・ネットワーク・URL を開く処理: 触れない。トークンの扱いは変えない
- 外部依存は足さない
