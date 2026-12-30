# Flake input updates

`.github/workflows/update-flake-lock.yml`は毎朝08:15 JST（cronはUTCの`15 23 * * *`）にmasterで`nix flake update`を実行し、差分があれば`flake.lock`だけをmasterへ直接コミットします。GitHub APIで署名付きコミットを作成し、更新処理中にmasterが進んだ場合は失敗して上書きを防ぎます。起動予定時刻はGitHub側の混雑で遅れることがあります。

## GitHub App

更新コミットによる`push` workflowを起動するため、リポジトリ専用GitHub Appの短命installation tokenを使用します。

1. GitHubのDeveloper settingsでGitHub Appを作成する。
2. Repository accessを`T4ko0522/dotfiles`のみに制限する。
3. Repository permissionsでContentsをRead and writeにする。
4. Appを`T4ko0522/dotfiles`へinstallする。
5. Client IDをRepository variable `FLAKE_UPDATER_CLIENT_ID`へ登録する。
6. Private keyをRepository secret `FLAKE_UPDATER_PRIVATE_KEY`へ登録する。

AppのWebhookは不要です。workflowは更新処理が完了し、差分がある場合だけ、有効期限の短いinstallation tokenを発行します。masterへの直接コミットを許可するbranch protection / rulesetの設定が必要です。

## Manual run

Actionsの`Update flake lock`から`workflow_dispatch`を実行します。手動実行でも更新対象はmasterです。更新がなければコミットは作成されません。

## キャッシュの公開

lock更新を含むmasterへのpushで`validate.yml`と`publish-cache.yml`が起動します。`publish-cache`はホストごとに`system.build.toplevel.outPath`をcf-edgeNixの最新の公開済みビルドと比較します。未公開のホストと出力パスが変わったホストだけが対象です。両方とも一致すれば事前ビルドと公開をスキップします。

公開処理は同時に実行されません。待機中のrunが新しいrunに置き換わることがあるため、各pushの個別完了は保証されません。

同じ出力を再公開するには、Actionsの`publish-cache`をmasterで手動実行します。`host`には`laptop`か`desktop`を指定し、両方を対象にする場合は空欄にします。
