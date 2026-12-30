# dotfiles

[mise dot](https://mise.jdx.dev/dotfiles.html) でホームディレクトリに設定ファイルを配置する。自宅の 3 環境では設定の履歴をローカルに保存し、手動で同期する。仕事用の 2 環境では追跡と同期を停止する。

## 環境の選択

`-E` に次の環境名を 1 つ指定する。環境名を省略すると、このリポジトリの設定ファイルは配置されない。

| 環境名 | 配置する設定 | 開発ツールの管理 | 履歴と同期 |
| --- | --- | --- | --- |
| [home-dev-linux](mise.home-dev-linux.toml) | Bash、tmux、Codex、mise | mise と apt | 追跡、手動同期 |
| [home-dev-wsl2](mise.home-dev-wsl2.toml) | Bash、tmux、Codex、mise、systemd | mise と apt、起動時の更新 | 追跡、手動同期 |
| [home-dev-win](mise.home-dev-win.toml) | WezTerm、VS Code | なし | 追跡、手動同期 |
| [work-wsl2](mise.work-wsl2.toml) | Bash、tmux、Codex | なし | 無効 |
| [work-win](mise.work-win.toml) | WezTerm、VS Code | なし | 無効 |

## ディレクトリ構成

[共通設定](mise.toml) で配置先とファイルの更新方法を定める。各環境では `mise.<環境名>.toml` を 1 つ選び、必要なグループと適用前後の処理を指定する。

```text
.
├── mise.toml
├── mise.<環境名>.toml
├── dotfiles/    ホームディレクトリに配置する設定と追跡対象の定義
├── bootstrap/   自宅用の開発ツールの定義、導入と更新のスクリプト
├── docs/        各アプリケーションの設定と導入手順
└── tests/       環境別の配置と履歴の検証
```

## 導入

Git と [mise](https://mise.jdx.dev/installing-mise.html) を PATH に置く。動作確認に使用した mise は 2026.12.19 である。mise のグローバル設定には既定の `~/.config/mise` を使う。

自宅の別の端末で既に履歴を共有している場合は、初回の配置前に [手動同期の手順](#自宅の履歴と手動同期) を確認する。

自宅の Linux と WSL2 では、先に [開発ツールの導入](docs/tools.md) を行う。Windows と仕事用の WSL2 では `bootstrap/setup.sh` を実行しない。リポジトリを取得していない場合は次のコマンドで取得する。

```sh
git clone https://github.com/moepig/dotfiles ~/src/dotfiles
```

## 設定ファイルの配置

リポジトリのルートで適用先を確認してから配置する。以下の例では仕事用の WSL2 を選択している。ほかの環境では 3 行の `work-wsl2` を同じ環境名に置き換える。

> [!IMPORTANT]
> 仕事用の設定を適用すると、そのユーザーの mise の履歴同期先を切断する。仕事用の WSL2 では、このリポジトリが登録した開発ツールの設定へのリンクも外す。自宅用の設定では、部分的に更新するファイルも含めてファイル全体が履歴に残る。適用前に [追跡対象](docs/overview.md#追跡対象) を確認する。

```sh
cd ~/src/dotfiles
mise trust
mise -E work-wsl2 dot diff
mise -E work-wsl2 dot apply
mise -E work-wsl2 dot status
```

更新時はリポジトリで `git pull --ff-only` を実行し、同じ環境名で差分を確認して再適用する。

## 自宅の履歴と手動同期

適用時に mise が追跡対象の変更を保存する。手作業で編集した内容は次のコマンドで保存し、履歴を確認する。

```sh
mise dot paths
mise dot save
mise dot history
```

同期先は初期状態では未登録である。共有する場合は、追跡ファイルと過去の履歴に認証情報などが含まれていないことを確認する。最初の端末では、履歴専用の空の非公開 Git リポジトリを用意し、次のコマンドの `<URL>` を置き換えて実行する。

> [!WARNING]
> `mise dot origin set` は `--sync manual` を指定しても、登録時に初回の送受信を行う。接続前に保存した履歴も送信対象となる。

```sh
mise dot origin set "<URL>" --sync manual
```

2 台目以降で履歴を共有する場合は、初回の `mise dot apply` より前に同じ同期先を登録する。`mise dot pull --dry-run` で対象を確認し、`mise dot pull` で共通の履歴を取り込んでから配置する。各端末で個別に保存を始めた履歴は [自動では統合できない](https://mise.jdx.dev/dotfiles/sync.html#unrelated-histories)。

> [!NOTE]
> `mise dot pull` は受信した変更を一括で反映する。環境名で配置対象を選択しても、受信対象は絞り込まれない。Windows と Linux などで受信するファイルを分ける場合は、同期先を分ける。

以後、保存した履歴を送受信するときは `mise dot sync` を実行する。受信した変更をホームディレクトリに反映するときは `mise dot pull` を実行する。リポジトリの設定を再適用すると管理対象の値は配置元に戻る。共有する設定の変更は配置元にも反映する。

## 関連ドキュメント

[設定と履歴の管理範囲](docs/overview.md) に配置の規則と追跡対象を示す。各アプリケーションの設定は [Bash](docs/bash.md)、[tmux](docs/tmux.md)、[Codex](docs/codex.md)、[mise](docs/mise.md)、[WezTerm](docs/wezterm.md)、[WezTerm のシェル統合](docs/wezterm-shell.md)、[VS Code](docs/vscode.md) を参照。
