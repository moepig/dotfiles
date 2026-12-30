# 設定の管理範囲

本ドキュメントは、環境ごとの設定ファイルの配置と開発ツールの管理を扱う。環境名と適用手順は [README](../README.md) を参照。

## 配置

[mise.toml](../mise.toml) の各グループは [dotfiles](../dotfiles/) 配下のディレクトリを配置元とする。既定ではグループ名と同じディレクトリを使い、`root` がある場合はその相対パスを使う。`mise.<環境名>.toml` で選択したグループだけを配置する。通常のファイルはコピーするため、リポジトリの更新だけでは配置済みのファイルは変化しない。

`~/.config/mise/config.local.toml` には [自宅用](../dotfiles/mise/home/config.local.toml) または [仕事用](../dotfiles/mise/work/config.local.toml) の設定をファイルごとコピーする。全環境で mise の履歴を無効にする。共通設定の `history.enabled = false` は初回の配置時から有効で、配置後はリポジトリの外でも有効になる。

自宅用の 3 環境では、[Git の共通設定と環境別の設定](config/git.md) もファイルごとコピーする。仕事用の環境では Git の設定を変更しない。同じユーザーで自宅用から仕事用に切り替えると、自宅用の名前、メールアドレス、認証ヘルパーの設定はそのまま残る。

既存の内容を部分的に更新するファイルを以下に示す。

| 対象 | 更新内容 |
| --- | --- |
| `~/.bashrc` | Bash の初期化ファイルを読み込む行を追加する |
| `~/.codex/config.toml` | [Codex の設定](../dotfiles/codex/config.toml) を統合し、権限を 0600 にする |
| `~/AppData/Roaming/Code/User/settings.json` | [VS Code の設定](../dotfiles/vscode/settings.json) を JSONC として統合する |

以前の設定から移行する場合、`mise dot apply` は `~/.config/mise/conf.d/` の `moepig-dotfiles.toml` と `moepig-dotfiles-wsl.toml` を削除する。`conf.d` 内のほかの設定ファイルと保存済みのローカル履歴は残る。

## 開発ツールとキャッシュ

自宅用の環境では、`mise dot apply` が `profiles/<環境名>/mise.toml` を [mise のグローバル設定](https://mise.jdx.dev/configuration.html#config-file-locations) として配置する。配置先は Linux と WSL2 では `~/.config/mise/conf.d/moepig-tools.toml`、Windows では `~/.config/mise/conf.d/moepig-win.toml` である。仕事用に切り替えると両方のファイルを削除する。導入済みのツールと他のグローバル設定は残る。

自宅では mise のダウンロードキャッシュの上限を 500 MiB、キャッシュの削除基準を未使用期間 7 日に設定する。仕事用ではダウンロードキャッシュを無効にする。いずれの設定も既存のキャッシュを直ちに削除する操作ではない。

## 検証

リポジトリのルートで Python 3.11 以降を使い、`python tests/profiles.py` を実行する。一時ホームに各環境の設定を 2 回配置し、既存の設定の保持、履歴の無効化、コピーしたファイルの取り込み、仕事用への切り替えを検証する。Windows 上では Windows 用の 2 環境を検証する。
