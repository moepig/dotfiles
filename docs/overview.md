# 設定と履歴の管理範囲

本ドキュメントは、環境ごとの設定ファイルの配置、履歴と同期の範囲、開発ツールの管理を扱う。環境名と適用手順は [README](../README.md) を参照。

## 配置

[mise.toml](../mise.toml) の各グループは [dotfiles](../dotfiles/) 配下の同名のディレクトリを配置元とする。`mise.<環境名>.toml` で選択したグループだけを配置する。通常のファイルはコピーするため、リポジトリの更新だけでは配置済みのファイルは変化しない。

自宅と仕事用の違いは `home` と `work` のグループで指定する。適用処理が始まる時点で履歴の有効・無効を決めるため、各環境のファイルにも `history.enabled` を指定する。適用後、リポジトリの外ではグローバル設定が有効になる。

既存の内容を部分的に更新するファイルを以下に示す。

| 対象 | 更新内容 |
| --- | --- |
| `~/.bashrc` | Bash の初期化ファイルを読み込む行を追加する |
| `~/.codex/config.toml` | [Codex の設定](../dotfiles/codex/config.toml) を統合し、権限を 0600 にする |
| `~/AppData/Roaming/Code/User/settings.json` | [VS Code の設定](../dotfiles/vscode/settings.json) を JSONC として統合する |
| `~/.config/mise/config.local.toml` | [自宅用](../dotfiles/home/config.local.toml) または [仕事用](../dotfiles/work/config.local.toml) の設定を統合する |

## 追跡対象

mise は [追跡対象](https://mise.jdx.dev/dotfiles/history.html) をグローバル設定から読み込む。自宅の環境では `~/.config/mise/conf.d/` に次の設定をコピーする。

| 適用先 | 設定ファイル | 追跡するファイル |
| --- | --- | --- |
| 自宅の Linux、WSL2 | [moepig-dotfiles.toml](../dotfiles/tracking/shell.toml) | `~/.bashrc`、Bash の初期化ファイル、tmux の設定と補助スクリプト、Codex の設定 |
| 自宅の WSL2 のみ | [moepig-dotfiles-wsl.toml](../dotfiles/tracking/wsl.toml) | 開発ツールの更新用のサービスとタイマー |
| 自宅の Windows | [moepig-dotfiles.toml](../dotfiles/tracking/desktop.toml) | WezTerm の設定、VS Code のユーザー設定 |

各ファイルを `mode = "track"` で個別に指定する。履歴には配置元にないキーとコメントも含まれる。セッション記録、プラグイン本体、キャッシュ、Codex の認証ファイルは追跡しない。

自宅では `history.sync = "manual"` とし、履歴の常時監視サービスは登録しない。履歴の保存と [同期](https://mise.jdx.dev/dotfiles/sync.html) は独立している。同期先を指定していない間も履歴を保存できる。

## 仕事用の環境

仕事用の環境では適用開始時から `history.enabled = false` とし、適用後もグローバル設定で無効にする。適用前のフックが mise の履歴同期先を切断し、配置処理が自宅用の追跡設定 2 ファイルを取り除く。既存の履歴や別途作成した追跡設定は削除しない。リポジトリの Git リモートには影響しない。

次のコマンドで有効な設定を確認できる。仕事用では順に `false`、追跡対象なし、同期先なしとなる。追跡対象が残っている場合は `mise dot paths` に表示された設定元を確認する。

```sh
mise settings get history.enabled
mise dot paths
mise dot origin
```

## 開発ツールとキャッシュ

[開発ツールの設定](../bootstrap/tools.toml) は自宅の Linux と WSL2 で [setup.sh](../bootstrap/setup.sh) が登録する。[mise が自動で読み込むファイル](https://mise.jdx.dev/configuration.html#config-file-locations) にツールの定義を置くと、リポジトリに入っただけで全環境のバージョン解決に影響する。このため定義は `bootstrap/tools.toml` に置き、自宅の Linux と WSL2 でのみグローバル設定から参照する。

自宅では mise のダウンロードキャッシュの上限を 500 MiB、キャッシュの削除基準を未使用期間 7 日に設定する。仕事用ではダウンロードキャッシュを無効にする。いずれの設定も既存のキャッシュを直ちに削除する操作ではない。履歴の Git リポジトリにはダウンロードキャッシュの上限は適用されない。

## 検証

リポジトリのルートで Python 3.11 以降を使い、`python tests/profiles.py` を実行する。一時ホームに各環境の設定を 2 回配置し、既存の設定の保持、追跡対象、履歴の有無、仕事用への切り替えを検証する。Windows 上では Windows 用の 2 環境を検証する。
