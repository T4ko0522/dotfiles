# AGENTS.md

このリポジトリで作業するエージェント向けのガイドです。実装前に構成と既存の責務分担を確認してください。

## 継続的インテグレーション

GitHub Actions で次の三つのワークフローを実行します。

- `validate.yml` はプルリクエスト、`master` ブランチへのプッシュ、手動実行を契機に、`nixfmt` で Nix の構文と整形を、`statix` と `deadnix` で静的解析の指摘と未使用の定義を確認します。プルリクエストと手動実行では `laptop` と `desktop` もビルドします。
- `publish-cache.yml` は `master` ブランチへのすべてのプッシュで `laptop` と `desktop` をビルドし、署名した成果物をキャッシュに公開します。手動実行では `host` で片方を指定でき、省略すると両方が対象になります。
- `update-flake-lock.yml` は毎朝 08:15（日本時間）にフレークの入力をすべて更新します。差分があれば、GitHub App のトークンを使って `flake.lock` を `master` ブランチへ直接署名付きでコミットします。手動実行もできます。

共通の Nix 導入手順とキャッシュ設定は `.github/actions/setup-nix/action.yml` にあります。フレークの更新に使う GitHub App の設定は `docs/flake-updates.md` を参照してください。

## 構成

- `flake.nix` はフレークの入力と Linux・Darwin のホスト構成を定義します。
- `nix-configs/lib/` には Linux と Darwin の構成を組み立てる関数と共有データを置きます。
- `nix-configs/hosts/` の `laptop/`、`desktop/`、`macmini/` にシステム構成と Home Manager 構成の起点を置きます。物理ホストの構成で自動生成されたハードウェア設定は、目的に必要な場合に変更してください。
- `nix-configs/linux/modules/` には単一機能を担当する NixOS モジュールを置きます。
- `nix-configs/linux/profiles/` には `base`、`workstation`、`gaming` など用途別の NixOS プロファイルを置きます。
- `nix-configs/darwin/` には macOS のシステムモジュールとプロファイルを置きます。Homebrew の設定もここで管理します。
- `nix-configs/home/` には Home Manager の設定を置きます。`profiles/common.nix` が両 OS 共通、`profiles/linux.nix` が Linux、`profiles/darwin.nix` が macOS の機能をまとめます。
- `nix-configs/home/modules/packages/` には用途別の Home Manager パッケージ一覧を置きます。
- `nix-configs/pkgs/` にはローカルパッケージの定義と関連ソース、共通および Linux 専用のパッケージ登録先を置きます。
- Corne キーボード用の udev ルールと XKB 定義は `nix-configs/linux/modules/hardware/files/` にあります。
- `docs/` にはキーバインドなどの文書を置きます。

## フレーク

Linux の対象は `x86_64-linux`、`macmini` の対象は `aarch64-darwin` です。

- `nixosConfigurations.laptop` は `laptop` のホスト構成です。
- `nixosConfigurations.desktop` は `desktop` のホスト構成です。
- `nixosConfigurations.default` は `laptop` の別名です。
- `darwinConfigurations.macmini` は nix-darwin、Home Manager、nix-homebrew を組み合わせた構成です。

Linux と Darwin の構成は、それぞれ `nix-configs/lib/mk-nixos.nix` と `nix-configs/lib/mk-macos.nix` で組み立てます。`macmini` は単一の構成で管理します。適用後は `mac-mode desktop` と `mac-mode server` でモードを切り替え、`mac-mode status` で状態を確認します。

構成を組み立てる関数の `specialArgs` と、Home Manager の `extraSpecialArgs` を確認してください。`dotfilesPath`、`username`、`homeDirectory`、`editor`、`localPackages` など、必要な既存の引数を使います。`keyboardLayout` は Linux 向けです。

## ファイルの配置

- 機種固有の値や設定は `nix-configs/hosts/` の該当ホストに置きます。
- `nix-configs/linux/modules/` には複数の構成で共有する単一機能の NixOS 設定を置きます。モジュールからプロファイルを読み込まないでください。
- `nix-configs/linux/profiles/` には用途別に機能をまとめます。個々の機能はモジュールに実装し、プロファイルは原則として `imports` で組み立てます。
- `nix-configs/darwin/modules/` と `nix-configs/darwin/profiles/` も同じ責務分担にします。
- `nix-configs/home/modules/` には Home Manager の個別機能を置き、`nix-configs/home/profiles/` で用途別にまとめます。
- アプリが書き戻さない静的な設定は `nix-configs/home/modules/**/files/` に置き、Home Manager から Nix ストア経由で配置します。
- アプリが書き戻す設定ファイルは、担当する Home Manager モジュールの `files/` に置き、`dotfilesPath` と `mkOutOfStoreSymlink` で管理します。
- `nix-configs/home/modules/packages/*.nix` の `home.packages` は、コマンドラインツール、開発、ゲームなど既存の分類に合わせてください。
- ローカルパッケージの生成や上流パッケージのビルド定義の補正は `nix-configs/pkgs/` に置きます。共通のローカルパッケージは `nix-configs/pkgs/default.nix`、Linux 専用のものは `nix-configs/pkgs/linux.nix` に登録します。Linux、Darwin、Home Manager の各モジュールからは `localPackages` で参照します。
- 追加キャッシュの URL と公開鍵は `nix-configs/lib/binary-caches.nix` に定義します。Linux・Darwin のモジュールと CI の共通アクションがこのファイルを読み込みます。
- モジュールを新設したら参照元の `imports` に、パッケージを新設したら対応するパッケージ登録先に追加します。フレークの評価に使う新規ファイルは Git の追跡対象にしてください。評価前に `git add -N <path>` を使うこともできます。

### Nix に埋め込むコードと設定

- シェルの埋め込みは、単一の処理、値の設定、ファイルの配置や調整、別プログラムの起動に限ります。行数にかかわらず、条件判定やループ、複数コマンドを組み合わせた制御は外部ファイルに置きます。
- Nix から起動するリポジトリ内のシェルスクリプトは Zsh に統一し、コマンドの生成には既存の `nix-configs/lib/write-zsh-application.nix` を使います。Nix のビルド工程や Home Manager の適用処理には、既定のシェル上で必要な呼び出しや状態の受け渡しを置けます。
- Nix から呼ぶリポジトリ内の Python スクリプトは、同じ挙動を保てる場合は Zsh に移します。外部アプリやビルドツールが使う Python は、利用元の依存関係として管理します。
- KDL、YAML、udev ルール、XKB、正規表現などの設定本体は、担当モジュールやパッケージのファイルとして配置します。ホストごとに変わる値や実行パスは Nix から渡します。Nixvim の Lua は埋め込みを許可します。
- Waybar と SwayNC の CSS 本体は外部ファイルに置きます。Nix で共通の配色を生成し、背景色もその配色を参照します。`t4ko.desktop.palette` で既定の配色を選び、`t4ko.desktop.paletteOverrides` に `base` や `fg` の `#RRGGBB` 値を渡して個別に上書きできます。

## エージェント用スキル

- [`T4ko0522/skills`](https://github.com/T4ko0522/skills) を唯一の直接依存先とし、選択したスキルと Home Manager モジュールを取り込みます。
- スキルの追加・更新と外部の取得元の選択は `T4ko0522/skills` で管理します。このリポジトリの `nix-configs/home/modules/agents/agent-skills.nix` は、配置先と既存ディレクトリの移行処理を設定します。

## Nix コードの規約

- Nix の書式は `nixfmt` の出力に従います。
- 新しいファイル名は小文字にし、単語の区切りにハイフンを使います。
- モジュールで使う引数は引数リストに名前を列挙し、参照元が分かるように `pkgs.foo` や `lib.foo` と書きます。モジュール内での `with` はパッケージ一覧の直前に限ります。計算値に名前を付ける場合は `let` を使います。
- 設定には既存のオプションや引数を優先します。それらで表現できず、ホストやプロファイルからの指定やモジュール間の共有が必要な値は `t4ko.*` のオプションとして定義します。型と説明を明示し、入力が省略されたときの値が必要なら既定値を定義します。
- `config` の値を条件にオプション定義を適用する場合は `lib.mkIf` を使い、値そのものを選ぶ場合は `if` を使います。ほかのモジュールから通常の定義で上書きできる既定値には `lib.mkDefault` を使います。`lib.mkForce` を使う場合は、上書きが必要な理由をコメントに書きます。
- 同じ理由で一緒に変更する設定は共通化します。値を受け渡すだけの関数や、まとまった設定を細切れにするファイル分割は避けます。
- コメントには、上流の制約や設定値を選んだ理由など、コードから読み取れない判断を書きます。
- 設定の移動や構造の整理では、構造の変更と挙動の変更を混ぜないでください。

## 開発方針

- このリポジトリではテスト駆動開発（TDD）を必須としません。変更に応じて Nix の構文確認、評価、ビルド、実環境での確認を行ってください。

## 変更時の注意

- ユーザーがコミットしていない変更を勝手に戻さないでください。
- 新しいテストファイルやテスト用データは追加しないでください。既存の CI コマンド、Nix の評価やビルド、実環境での動作確認を使います。
- パッケージを追加するときは、システム全体とユーザー単位のどちらで管理するか確認してください。個人用のアプリやコマンドラインツールは、通常 `nix-configs/home/modules/packages/` に追加します。
- `dogdns` のように nixpkgs から削除されたパッケージは、評価エラーの案内に従って代替パッケージを使ってください。
- 秘密情報やトークンを Git の追跡対象ファイルに追加しないでください。

## 検証の目安

静的解析、整形、型の確認は全体に対して実行して構いません。テストとビルドは変更の影響範囲に限定し、全体の実行はコミット、プッシュ、プルリクエスト作成時も GitHub Actions に任せます。明示的に依頼された場合のみ、ローカルで全体を実行します。

Darwin 固有の検証は macOS 上で実行し、Linux の評価結果とは区別して報告してください。

パッケージの追加や NixOS モジュールの変更では、必要に応じて次も確認します。

```sh
nix eval .#nixosConfigurations.default.config.home-manager.users.t4ko.home.packages --apply 'xs: builtins.length xs'
nix eval .#nixosConfigurations.default.config.boot.kernelPackages.kernel.version --raw
```
