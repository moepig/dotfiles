# dotfiles

[mise dot](https://mise.jdx.dev/dotfiles.html) で環境ごとの設定ファイルをホームディレクトリに配置する。

[初回導入](#初回導入) ・ [利用中の操作](#利用中の操作)

## 環境の選択

`-E` に次の環境名を 1 つ指定する。環境名を省略すると設定は配置されない。

| 環境名 | 配置する設定 | 開発ツールの管理 |
| --- | --- | --- |
| [home-dev-linux-sub](mise.home-dev-linux-sub.toml) | Git、Bash、tmux、Codex、mise、systemd | [mise のツール一覧](profiles/home-dev-linux-sub/mise.toml)、apt、起動時の更新 |
| [home-dev-linux-wsl2](mise.home-dev-linux-wsl2.toml) | Git、Bash、tmux、Codex、mise、systemd | [mise のツール一覧](profiles/home-dev-linux-wsl2/mise.toml)、apt、起動時の更新 |
| [home-dev-win](mise.home-dev-win.toml) | Git、WezTerm、VS Code、mise | [GitHub CLI](profiles/home-dev-win/mise.toml) |
| [work-wsl2](mise.work-wsl2.toml) | Bash、tmux、Codex | なし |
| [work-win](mise.work-win.toml) | WezTerm、VS Code | なし |

仕事用の環境では、このリポジトリで設定ファイルのみを管理する。アプリケーションは別途インストールする。

## 初回導入

### 準備

Git と [mise](https://mise.jdx.dev/installing-mise.html) を PATH に追加する。Debian 系の Linux と WSL2 で開発ツールを導入する場合は、[OS の準備](docs/tools.md#os-の準備) を済ませておく。

以下の `home-dev-linux-wsl2` を使う環境名に置き換える。取得済みの場合は `git clone` を省略する。

```sh
git clone https://github.com/moepig/dotfiles "$HOME/src/moepig/dotfiles"
cd "$HOME/src/moepig/dotfiles"
mise trust
```

### ツールの導入

仕事用ではこの手順を省略する。自宅用では、`-C` で環境別のツール定義があるディレクトリを指定する。

```sh
mise -C profiles/home-dev-linux-wsl2 trust
mise install -C profiles/home-dev-linux-wsl2
```

### 設定ファイルの配置

```sh
mise -E home-dev-linux-wsl2 dot apply
```

適用前に差分を見たい場合は、`dot apply` を `dot diff` に置き換える。

`home-dev-linux-sub` と `home-dev-linux-wsl2` では、配置時に tmux プラグインと WezTerm のシェル統合を取得し、次回起動時の自動更新タイマーを有効にする。

## 利用中の操作

### 設定の更新

初回と同じ環境名を指定する。ホーム側の変更を残す場合は、先に [変更を取り込む](#ホーム側の変更を取り込む)。

```sh
cd "$HOME/src/moepig/dotfiles"
git pull
mise -E home-dev-linux-wsl2 dot apply
```

### 配置済みの定義からツールを導入する

自宅用の環境でツール定義が変わった場合は、設定の更新後に実行する。配置済みのグローバル設定を使うため、リポジトリの外からでも実行できる。

```sh
mise install -C "$HOME"
```

### ホーム側の変更を取り込む

リポジトリのルートで、`--dry-run` で対象を確認してから、`mise dot add` で変更を取り込む。

```sh
mise -E home-dev-linux-wsl2 dot add --local --changed --no-apply --dry-run
mise -E home-dev-linux-wsl2 dot add --local --changed --no-apply
```

#### 一部の変更のみ取り込む

例えば tmux の設定だけを取り込む場合は、`--changed` の代わりに配置先を指定する。

```sh
mise -E home-dev-linux-wsl2 dot add --local --no-apply ~/.config/tmux/tmux.conf
```

[部分的に更新するファイル](docs/overview.md#配置) は一括取り込みの対象外である。共有するキーや行だけをリポジトリ側で編集する。

## 関連ドキュメント

- [設定の管理範囲と配置の規則](docs/overview.md)
- [開発ツールの導入と更新](docs/tools.md)
- [アプリケーション別の設定](docs/config/)
