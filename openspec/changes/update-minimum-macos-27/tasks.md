# Tasks

## 1. ビルド設定（D1）

- [ ] 1.1 `Mewbell.xcodeproj/project.xcproj` のプロジェクトのビルド設定で、`MACOSX_DEPLOYMENT_TARGET` を `27.0` にし、`ARCHS` を `arm64` にする。`xcodebuild -project Mewbell.xcodeproj -scheme Mewbell -configuration Release -showBuildSettings` で `ARCHS = arm64` と `MACOSX_DEPLOYMENT_TARGET = 27.0` を確かめる。Release をビルドし、`lipo -archs` で実行ファイルが `arm64` だけなこと、Info.plist の `LSMinimumSystemVersion` が `27.0` なことを確かめる。

## 2. 配布物の検査（D2）

- [ ] 2.1 `scripts/lib/verify-app.sh` の `VERIFY_APP_REQUIRED_ARCHS` を `(arm64)` にする。`scripts/tests/verify-app-test.sh` を、`arm64` だけの実行ファイルで通ること、`x86_64` だけの実行ファイルで `arm64` が無いことを表示して落ちることを確かめる形に直す（universal の実行ファイルは作らない）。`bash scripts/tests/verify-app-test.sh` が通ることを確かめる。
- [ ] 2.2 `bash scripts/package-release.sh 0.0.0` を手元で実行し（バージョンの一致の検査で落ちるときは、プロジェクトのバージョンに合わせる）、検査を通って zip ができることを確かめる。`build/dist/` はコミットしない。

## 3. Homebrew Cask の雛形（D3）

- [ ] 3.1 `packaging/homebrew/mewbell.rb.template` の `depends_on macos:` を `:golden_gate` にする。リリースのワークフローが雛形を描いて確かめる処理（`Render and check the cask`）を手元で同じように実行できるなら実行し、通ることを確かめる。できなければ、どこを確かめられなかったかを PR 本文に書き、次のリリースの tap の PR の CI で確かめる。

## 4. 文書（D4）

- [ ] 4.1 README.md の対応 OS（冒頭と動作環境）を macOS 27 以降にし、macOS 26 の Mac と Intel Mac では 0.7.2 までの版を使うことを書く。CLAUDE.md の対応 OS、SETUP.md の Deployment target、`openspec/config.yaml` の context の `macOS 26+` を macOS 27 にする。`grep -rn "macOS 26\|:tahoe\|x86_64" --exclude-dir=node_modules --exclude-dir=build --exclude-dir=archive .` で、残っているのが意図したもの（README の「0.7.2 まで」の案内など）だけなことを確かめる。

## 5. 確認

- [ ] 5.1 `xcodebuild -project Mewbell.xcodeproj -scheme Mewbell test`、`bash scripts/lint.sh`、`MEWBELL_WARNINGS_AS_ERRORS=YES` の Debug と Release のビルド、`bash scripts/tests/verify-app-test.sh`、`pnpm exec openspec validate --all --strict` が通ることを確かめる。`bash scripts/run.sh` で起動し、ポップオーバーが開いて一覧が出ることを確かめる。

## 6. レビュー

- [ ] 6.1 別コンテキストの opus サブエージェントで `simplify` を実行する。変更を確かめてから取り込む。
- [ ] 6.2 別コンテキストの opus サブエージェントで `code-review` を effort medium で実行する。指摘ごとに直すか直さないかを決め、直さないものは理由を PR 本文に書く。直した量が多いときは 6.2 をもう一度新しいサブエージェントで行う。

## Workflow follow-up

- レビューを終えたら `/openspec-archive-change update-minimum-macos-27` で archive し、PR を ready にする。
- リリースの後、homebrew-tap の Cask の PR の CI（`brew audit --cask`）が `:golden_gate` で通ることを確かめる。
