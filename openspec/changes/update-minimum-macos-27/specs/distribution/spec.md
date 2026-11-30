## MODIFIED Requirements

### Requirement: 署名と entitlement の検査

配布物を作る処理は、Release でビルドした `Mewbell.app` について次をすべて確かめ、1 つでも満たさないときは配布物を作らずに失敗しなければならない（MUST）。

- `codesign --verify --deep --strict` が通る（ad-hoc 署名でよい）
- コード署名のフラグに Hardened Runtime（`runtime`）が含まれる

Gatekeeper の評価（`spctl --assess`）は ad-hoc 署名では通らないため、検査の条件にしてはならない（MUST NOT）。

#### Scenario: 検査を通る

- **GIVEN** Release ビルドが Hardened Runtime 付きで ad-hoc 署名され、緩める entitlement と ATS の例外が無く、実行ファイルが `arm64` を含み、バージョンが `0.2.0`
- **WHEN** バージョン `0.2.0` として検査する
- **THEN** 検査を通る

#### Scenario: Hardened Runtime が無効

- **GIVEN** Release ビルドのコード署名のフラグに `runtime` が無い
- **WHEN** 検査する
- **THEN** Hardened Runtime が無効なことを表示して失敗する

### Requirement: 署名と entitlement の検査の Info.plist と実行ファイル

配布物を作る処理は、Release でビルドした `Mewbell.app` について次をすべて確かめ、1 つでも満たさないときは配布物を作らずに失敗しなければならない（MUST）。

- Info.plist に `NSAppTransportSecurity` の例外（`NSAllowsArbitraryLoads` などの緩める設定と `NSExceptionDomains`）が無い
- Info.plist の `CFBundleIdentifier` が `com.codingfeline.mewbell`、`CFBundleShortVersionString` と `CFBundleVersion` がリリースのバージョンと一致する
- 実行ファイルが `arm64` を含む（対応 OS の macOS 27 は Apple シリコンだけで動くので、`x86_64` は求めない）

#### Scenario: バージョンがタグと違う

- **GIVEN** Release ビルドの `CFBundleShortVersionString` が `0.1.0`
- **WHEN** バージョン `0.2.0` として検査する
- **THEN** 一致しないことを表示して失敗する

#### Scenario: arm64 が無い

- **GIVEN** Release ビルドの実行ファイルが `x86_64` だけを含む
- **WHEN** 検査する
- **THEN** `arm64` が無いことを表示して失敗し、配布物は作られない

#### Scenario: arm64 だけで通る

- **GIVEN** Release ビルドの実行ファイルが `arm64` だけを含み、ほかの条件を満たす
- **WHEN** 検査する
- **THEN** 実行ファイルのアーキテクチャの検査は通る

### Requirement: Homebrew Cask の中身

Homebrew Cask（`Casks/mewbell.rb`）は次を満たさなければならない（SHALL）。

- `version` がリリースのバージョン、`sha256` が zip の SHA-256 と一致する
- `url` が `https://github.com/yshrsmz/mewbell/releases/download/v#{version}/Mewbell-#{version}.zip` である
- `depends_on macos: :golden_gate`（macOS 27 以上。今の Homebrew では `">= :golden_gate"` ではなくこの書き方）を持つ
- `app "Mewbell.app"` で `/Applications` に入れる
- アンインストールのときに `com.codingfeline.mewbell` を終了させる

#### Scenario: Cask でインストールする

- **GIVEN** `yshrsmz/tap` を tap して `brew trust` 済みの macOS 27 の Mac
- **WHEN** ユーザーが `brew install --cask yshrsmz/tap/mewbell` を実行する
- **THEN** `/Applications/Mewbell.app` が入り、`caveats` が表示される
- **AND** 初回起動で Gatekeeper に止められ、システム設定の「このまま開く」で起動できる

#### Scenario: macOS 26 の Mac には入らない

- **GIVEN** `yshrsmz/tap` を tap して `brew trust` 済みの macOS 26 の Mac
- **WHEN** ユーザーが `brew install --cask yshrsmz/tap/mewbell` を実行する
- **THEN** Homebrew が macOS 27 以上を要ることを表示してインストールしない

### Requirement: Homebrew Cask の中身の Gatekeeper の扱い

Cask は quarantine 属性を消してはならず（MUST NOT）、`postflight` や `postflight_steps` などで `xattr` を実行したり Gatekeeper を迂回したりする処理を入れてはならない（MUST NOT）。

#### Scenario: quarantine 属性を残す

- **GIVEN** `yshrsmz/tap` を tap して `brew trust` 済みの macOS 27 の Mac
- **WHEN** ユーザーが `brew install --cask yshrsmz/tap/mewbell` を実行する
- **THEN** `/Applications/Mewbell.app` の quarantine 属性は残り、Cask は `xattr` を実行しない
