# codex

本ドキュメントは、Codex の設定を扱う。

`~/.codex/config.toml` の既存内容へ、管理対象のキーのみを統合する。ファイル全体は管理しない。

## 管理対象のキー

適用によって値が定まるキーを、以下にまとめる。

| キー | 値 | 内容 |
| --- | --- | --- |
| `approval_policy` | `"on-request"` | コマンドの承認が必要かを Codex が判断する |
| `sandbox_mode` | `"workspace-write"` | カレントワークスペースと追加された書き込み可能ディレクトリへの書き込みを許可する |
| `tui.animations` | `false` | TUI のアニメーションを無効にする |

## 統合の規則

mise は [config.toml](../../dotfiles/codex/config.toml) のキーを再帰的に統合する。管理対象外のキーとコメントは保持する。ファイルの権限は 0600 とする。配置元からキーを削除しても、適用先の値は残る。
