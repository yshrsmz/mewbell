# Mewbell

macOS のメニューバーに常駐し、複数の GitHub アカウント（github.com / GHE Cloud データレジデンシー `*.ghe.com` / GHES 3.13+）の通知をまとめて受け取るアプリです。認証には [gh CLI](https://cli.github.com/) のログイン情報をそのまま使い、アプリ独自のログイン（PAT の入力や OAuth App）は持ちません。

> [!NOTE]
> 開発中です（マイルストーン M5）。gh CLI にログイン済みのアカウントごとに未読の通知を取得してメニューバーのポップオーバーに一覧し、新しい通知を macOS の通知で知らせます。一覧からスレッドを既読・Done にしたり、アカウントごとにすべて既読にしたりでき、設定画面でアカウントごとの取得や通知、gh の場所を変え、Diagnostics で gh とアカウントの状態を確かめられます。
>
> gh 2.40.0 以降が必要です（`gh auth token --user` を使うため）。

## インストール

macOS 27 以降（Apple シリコンの Mac）で動きます。macOS 26 の Mac と Intel Mac では、[0.7.2](https://github.com/yshrsmz/mewbell/releases/tag/v0.7.2) までの版を使ってください。先に [gh CLI](https://cli.github.com/) を入れて `gh auth login` でログインしておいてください。

### Homebrew

```bash
brew tap yshrsmz/tap
brew trust --cask yshrsmz/tap/mewbell   # サードパーティの tap の cask は、信頼するまで Homebrew が読み込まない
brew install --cask yshrsmz/tap/mewbell
```

`brew trust --tap yshrsmz/tap` で tap 全体を信頼することもできます。

### GitHub Releases

[Releases](https://github.com/yshrsmz/mewbell/releases) から `Mewbell-X.Y.Z.zip` をダウンロードして展開し、`Mewbell.app` を `/Applications` に移します。

### 初回起動（Gatekeeper）

Mewbell は ad-hoc 署名で、Apple の notarize を受けていません。そのため、初回の起動で macOS に「開けません」と止められます。次の手順で開いてください。

1. 一度 Mewbell を起動しようとして、止められたダイアログを「完了」で閉じる（「ゴミ箱に入れる」は押さない）
2. システム設定 → プライバシーとセキュリティ を開く
3. 下の方にある「"Mewbell" は Mac を保護するためにブロックされました」の「このまま開く」を押し、確認でもう一度「開く」を押す

Gatekeeper をシステム全体で無効にする必要はありません（しないでください）。

### 更新

```bash
brew upgrade --cask mewbell
```

Releases から入れた場合は、新しい zip の `Mewbell.app` で置き換えます。どちらの場合も、更新の後の最初の起動で、また上の「このまま開く」の操作が要ります。

macOS 26 の Mac と Intel Mac では、0.8.0 からの版を入れられません。`brew upgrade` は macOS 27 以上が要ることを表示して止まり、入っている版（0.7.2 まで）はそのまま残って動きます。

### アンインストール

```bash
brew uninstall --cask mewbell          # アプリだけを消す
# または
brew uninstall --cask --zap mewbell    # 設定（~/Library/Preferences/com.codingfeline.mewbell.plist）と ~/Library/Application Support/com.codingfeline.mewbell も消す
```

Releases から入れた場合は、`/Applications/Mewbell.app` をゴミ箱に入れます。ログイン時に起動するように登録していた場合は、先に Mewbell の設定でオフにしておくか、消した後にシステム設定 → 一般 → ログイン項目と機能拡張 に残っていれば外してください（Homebrew の `zap` では外せません）。

## 通知の取得

- 取得するのは未読の通知だけです（`GET /notifications` に `all=false`、`participating=false`）。自分が関わっていないウォッチ中のリポジトリの通知も含みます。設定でアカウントごとに、参加しているスレッドだけ（`participating=true`）にできます
- アカウントごとに独立してポーリングします。間隔は API の `X-Poll-Interval` に従い、60 秒より短くはしません。変化が無ければ `304 Not Modified` で済ませます。ただし `304` だけでは古い通知の増減や Web での既読を見落とすので、5 分ごとと再読み込みボタンを押したときは条件を付けずに取り直します。再読み込みボタンを押すと、次の予定を待たずにすぐ取り直し、終わるまでボタンが読み込み中の表示になります（アカウントごとに 10 秒に 1 回まで。レート制限中は早めません）
- ポップオーバーの一覧のスレッドや macOS の通知をクリックすると、その Pull request や Issue をブラウザで開き、既読にします
- 一覧はアカウント → リポジトリの 2 段にまとめ、Pull request と Issue の行には `#1234` の形で番号を出します
- Pull request と Issue の行には、何が起きたか（`Commented by bob`、`Merged by alice`、`Pushed commits` など）と、今の状態（Open・Draft・Merged・Closed など）を表すアイコンを出します。macOS の通知の本文にも、何が起きたかを入れます。これは Issue と Timeline の API から、スレッドの更新日時にいちばん近い出来事を選んで決めます。近い出来事が無いとき（コミットを作ってから時間を置いて push したときなど）は出しません。取得は更新されたスレッドだけで、1 スレッドにつき通常 2 リクエストです
- アカウントとリポジトリは見出しのクリックで折りたためます。折りたたんだ見出しには件数を出します。折りたたんだところに新しい通知（新しいスレッドか、新しい動きがあったスレッド）が届くと、そのアカウントとリポジトリを自動で開きます。折りたたんだ状態は Mewbell を終了するまで覚えていて、再起動するとすべて開いた状態に戻ります（ディスクには保存しません）。アカウントを無効にしたり gh からログアウトしたりすると、そのアカウントの折りたたみは捨てて開いた状態に戻します
- 一覧の行にマウスを載せると「既読にする」「Done にする」のボタンが出ます（右クリックのメニューにもあります）。どちらもブラウザは開きません。Done は GitHub の受信箱から消す操作で、取り消せません
- アカウントの見出しのボタンで、そのアカウントの通知をすべて既読にできます。1 回目のクリックで確認の表示に変わり、5 秒以内にもう一度押したときだけ実行します。一覧に出ているいちばん新しいスレッドより後に届いた通知は既読にしません
- アカウントの見出しのボタンで、そのアカウントのホストの Web の通知一覧（`https://<host>/notifications`）をブラウザで開けます。絞り込みは付けず、既読にもしません。ブラウザで同じホストの別のアカウントにログインしているときは、そのアカウントの一覧が開きます
- 既読・Done・すべて既読が失敗したときは、そのアカウントの区画に 1 行で知らせます。未読のままのスレッドは次の取得で一覧に戻り、その取得が成功すると知らせは消えます
- 1 回の取得で取るのは新しい順に 500 件（50 件 × 10 ページ）までです。それより古い未読があるときは、区画にそのことを出します。このときの「すべて既読」は件数を出さずに `Mark all as read?` と確認し、一覧に出ていない古い未読もまとめて既読にします
- 新しく届いたスレッドと、新しい動きがあったスレッドを macOS の通知で知らせます（1 スレッド 1 通知）。起動直後にすでにある未読は通知しません。Mewbell で既読や Done にしたスレッドの通知はすぐに、Web などで既読にしたものは次の取得で取り下げます
- メニューバーの猫アイコンの横に、全アカウントの未読の合計を出します
- gh のトークンに `repo` も `notifications` も無いアカウントは止まり、`gh auth refresh --hostname <host> --scopes repo` を案内します

## 設定

ポップオーバーの歯車のボタン（または ⌘,）で設定ウィンドウを開きます。変更はすぐに反映されます。設定は UserDefaults に保存し、トークンは保存しません。

- General: ログイン時に起動する、macOS の通知に音を付ける
- Accounts: アカウントごとに、有効・無効、参加しているスレッドだけにする、macOS の通知を出す。無効にしたアカウントはポーリングを止め、メモリ上のトークンを捨て、`gh auth token` も実行しません。参加しているスレッドだけにしたアカウントの「すべて既読」は、一覧に出ていない未読も既読にします（GitHub の API に絞り込みが無いため）
- gh: gh の実行ファイルのパスと、gh の設定ディレクトリの上書き。Finder から起動した Mewbell にはシェルで設定した `GH_CONFIG_DIR` が渡らないので、シェルで別の設定ディレクトリを使っているときはここで指定します（gh を実行するときにも `GH_CONFIG_DIR` として渡します）

- Diagnostics: 使っている gh のパスと見つけ方、バージョン、gh の設定ディレクトリとその決め方、アカウントごとのトークンの状態（トークンそのものは出しません）、取得の状態、最後に取得した時刻と次の取得の時刻、ポーリングの間隔、トークンのスコープ、件数、最後の取得と操作の失敗。「Copy」で同じ内容をテキストでコピーできます（不具合の報告に貼れるように。トークンらしい文字列は伏せ字にし、API の URL とスレッドの件名は含めません）。タブを開いても gh の実行や通知の取得はしません

「ログイン時に起動する」は、その時点の Mewbell.app の場所を登録します。`build/Debug` のビルドを登録すると、ビルドし直しや移動で外れることがあるので、`/Applications` に置いたビルドで使ってください。

## 動作環境

- macOS 27 以降（Apple シリコンの Mac）。macOS 26 の Mac と Intel Mac では 0.7.2 までの版が動きます
- 開発には、macOS 27 の Apple シリコンの Mac と Xcode 27.2 以降が必要です（プロジェクトは JSON 形式の `project.xcproj`。テストのホストのアプリは macOS 27 以上の `arm64` でしか起動しない）

## 開発

### 前提ツール

- [mise](https://mise.jdx.dev/): swiftlint と Node.js・pnpm（仕様管理の [OpenSpec](https://github.com/Fission-AI/OpenSpec) CLI に使う）のバージョンを固定しています

```bash
mise install                                      # mise.toml / mise.lock の swiftlint と Node.js・pnpm を入れる
pnpm install --frozen-lockfile --ignore-scripts   # OpenSpec CLI をプロジェクトローカルに入れる
```

### ビルド・テスト・lint

```bash
bash scripts/build.sh        # build/Debug/Mewbell.app を作る（Release は引数に Release）
xcodebuild -project Mewbell.xcodeproj -scheme Mewbell test
bash scripts/lint.sh         # swift-format（Xcode 同梱）と swiftlint
bash scripts/format.sh       # swift-format で整形する
bash scripts/run.sh          # ビルドして起動する（起動中の Mewbell は終了させる）

# push 前の確認: 警告をエラー扱いにして Debug と Release をビルドする
xcodebuild -project Mewbell.xcodeproj -scheme Mewbell -configuration Debug MEWBELL_WARNINGS_AS_ERRORS=YES build
xcodebuild -project Mewbell.xcodeproj -scheme Mewbell -configuration Release MEWBELL_WARNINGS_AS_ERRORS=YES build
```

CI（GitHub Actions）は ubuntu で lint と OpenSpec の検証だけを回します。ビルドとテストは CI で実行されないので、push する前に手元でテスト、lint、警告をエラー扱いにした Debug と Release のビルドを通してください。

### リリース

リリースは [release-please](https://github.com/googleapis/release-please) と GitHub Actions（`.github/workflows/release.yml`）で行います。

1. `main` に PR をマージするたびに、release-please が Release PR を作る・更新する。バージョンは Conventional Commits（`feat:` は minor、`fix:` は patch。1.0.0 より前は破壊的変更も minor）で決まり、`project.xcproj` の `MARKETING_VERSION`（`CURRENT_PROJECT_VERSION` はこれを参照する）と `CHANGELOG.md` を書き換える
2. Release PR をマージすると、タグ `vX.Y.Z` と draft の Release ができる
3. macOS ランナー（`xcode-27` イメージ）がタグからテストとビルドを行い、署名と entitlement を検査して（`scripts/lib/verify-app.sh`）、zip・SHA-256・Cask（`mewbell.rb`。`brew style` と `brew audit` を通す）を作る。別のジョブがそれらに build provenance attestation を付けて添付してから、Release を公開する（tap は添付の `mewbell.rb` を使うので、手で直すときも 3 つとも添付する）
4. 公開の後に [homebrew-tap](https://github.com/yshrsmz/homebrew-tap) へ知らせ、tap 側が Cask を更新する PR を作って、CI が通ったら自動でマージする

最初の版は `release-please-config.json` の `initial-version`（`0.1.0`）で決まります。タグが 1 つも無いと release-please はマニフェスト（`0.0.0`）を前の版として使わず、`initial-version` が無いと `1.0.0` を出すためです。どちらも、最初のリリースが済むまでは変えないでください。

配布物は手元でも `bash scripts/package-release.sh X.Y.Z` で同じように作れます（`build/dist/X.Y.Z/` に置き、添付や公開はしません）。

うまくいかなかったとき:

- ビルドや検査で失敗すると、Release は draft のまま残り、公開も tap の更新もされません。ランナーの一時的な失敗なら `gh run rerun <run-id> --failed` でやり直します。「Re-run all jobs」でやり直したときや、やり直せる期間（30 日）を過ぎたときは、`gh workflow run release.yml --ref main -f tag=vX.Y.Z` でそのタグをビルドし直します（公開済みなら tap への知らせだけを送り直します）
- コードを直す必要があるときは、draft の Release とタグをそのまま残して、修正の PR をマージします。release-please は `.release-please-manifest.json` とタグ `vX.Y.Z` を前の版として扱い、次の版の Release PR を作ります（X.Y.Z は公開されない版になります）。次の版を公開した後で、古い draft の Release は消してかまいません（`gh release delete vX.Y.Z`。タグは残します）
- ランナーのイメージが変わって Xcode が見つからないと、`Check Xcode` で止まります。手元の Xcode とそろえて、`release.yml` の `XCODE_APP` と `XCODE_BUILD` を上げます
- `.claude/rules/security.md` の「アプリとビルドの設定」を変えたときは、`scripts/lib/verify-app.sh` の検査も見直します

リリースには GitHub App を 2 つ使います（mewbell 用と homebrew-tap 用）。秘密鍵は、それぞれのリポジトリの、`main` だけに限定した Environment `release` のシークレットに置いています。鍵が漏れたおそれがあるときは、App の設定で鍵を失効させて新しい鍵を作り、シークレットを置き換えます。

### 進め方

仕様は [OpenSpec](https://github.com/Fission-AI/OpenSpec) で管理しています。正本は `openspec/specs/`、作業中の変更は `openspec/changes/` にあります。詳しくは [CLAUDE.md](CLAUDE.md) を参照してください。

## ライセンス

[MIT](LICENSE)
