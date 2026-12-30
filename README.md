# dotfiles

[mise dot](https://mise.jdx.dev/dotfiles.html) でホームディレクトリに設定ファイルを配置する。設定の変更履歴は Git で管理し、この公開リポジトリを通じて端末間で共有する。

## 環境の選択

`-E` に次の環境名を 1 つ指定する。環境名を省略すると、このリポジトリの設定ファイルは配置されない。

| 環境名 | 配置する設定 | 開発ツールの管理 |
| --- | --- | --- |
| [home-dev-linux](mise.home-dev-linux.toml) | Git、Bash、tmux、Codex、mise | mise と apt |
| [home-dev-wsl2](mise.home-dev-wsl2.toml) | Git、Bash、tmux、Codex、mise、systemd | mise と apt、起動時の更新 |
| [home-dev-win](mise.home-dev-win.toml) | Git、WezTerm、VS Code、mise | mise で GitHub CLI を管理 |
| [work-wsl2](mise.work-wsl2.toml) | Bash、tmux、Codex | なし |
| [work-win](mise.work-win.toml) | WezTerm、VS Code | なし |

## ディレクトリ構成

[共通設定](mise.toml) で配置先とファイルの更新方法を定める。各環境では `mise.<環境名>.toml` を 1 つ選び、必要なグループと適用前後の処理を指定する。

```text
.
├── mise.toml
├── mise.<環境名>.toml
├── dotfiles/    ホームディレクトリに配置する設定
├── bootstrap/   自宅用の開発ツールの定義、導入と更新のスクリプト
├── docs/        各アプリケーションの設定と導入手順
└── tests/       環境別の配置と取り込みの検証
```

## 導入

Git と [mise](https://mise.jdx.dev/installing-mise.html) を PATH に置く。動作確認に使用した mise は 2026.12.19 である。mise のグローバル設定には既定の `~/.config/mise` を使う。

自宅用の環境では [Git の認証ヘルパー](docs/git.md) を用意する。Linux と WSL2 では配置前に Git Credential Manager を用意する。Windows では配置後に GitHub CLI を導入する。

自宅の Linux と WSL2 では、先に [開発ツールの導入](docs/tools.md) を行う。Windows と仕事用の WSL2 では `bootstrap/setup.sh` を実行しない。リポジトリを取得していない場合は次のコマンドで取得する。

```sh
git clone https://github.com/moepig/dotfiles ~/src/dotfiles
```

## 設定ファイルの配置

リポジトリのルートで差分を確認してから配置する。以下の例では自宅用の WSL2 を選択している。ほかの環境では `home-dev-wsl2` を適用先の環境名に置き換える。

> [!IMPORTANT]
> 全環境で `~/.config/mise/config.local.toml` を、自宅用では `~/.gitconfig` もファイルごと置き換える。手元に残したい設定は配置前に退避する。仕事用の環境では Git の設定を変更しない。仕事用の WSL2 では、このリポジトリが登録した開発ツールの設定へのリンクを外す。

```sh
cd ~/src/dotfiles
mise trust
mise -E home-dev-wsl2 dot diff
mise -E home-dev-wsl2 dot apply
mise -E home-dev-wsl2 dot status
```

別の端末の変更を反映するには、リポジトリで `git pull --ff-only` を実行し、差分を確認して再適用する。ホーム側に残したい変更がある場合は、更新前に次の手順で取り込んでコミットする。

## ホーム側の変更を取り込む

コピーで配置したファイルは [mise dot add](https://mise.jdx.dev/cli/dotfiles/add.html) で配置元に書き戻せる。リポジトリのルートで、配置時と同じ環境名を指定する。`--local` はこのプロジェクトの設定を使用し、`--no-apply` は取り込み後の再配置を省略する。

変更されたファイルをまとめて取り込む場合は、先に `--dry-run` で対象を確認する。

```sh
mise -E home-dev-wsl2 dot add --local --changed --no-apply --dry-run
mise -E home-dev-wsl2 dot add --local --changed --no-apply
```

tmux の設定だけを取り込む場合は、`--changed` の代わりに配置先を指定する。

```sh
mise -E home-dev-wsl2 dot add --local --no-apply ~/.config/tmux/tmux.conf
```

[部分的に更新するファイル](docs/overview.md#配置) は一括取り込みの対象外である。共有するキーや行だけをリポジトリ側で編集する。

> [!WARNING]
> コピーで配置したファイルは内容全体が取り込まれる。`git status --short` と `git diff` で変更を確認し、新規ファイルの内容も確認する。認証情報や端末固有の設定を除いてから、共有するファイルをコミットしてプッシュする。

## 関連ドキュメント

[設定の管理範囲](docs/overview.md) に配置の規則と管理対象を示す。各アプリケーションの設定は [Bash](docs/bash.md)、[tmux](docs/tmux.md)、[Codex](docs/codex.md)、[mise](docs/mise.md)、[WezTerm](docs/wezterm.md)、[WezTerm のシェル統合](docs/wezterm-shell.md)、[VS Code](docs/vscode.md) を参照。
