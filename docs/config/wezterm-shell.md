# wezterm-shell

本ドキュメントは、WezTerm のシェル統合スクリプトの取得、読み込み、およびスクリプトが端末へ通知する内容を扱う。

## スクリプトの取得

[shell-extras.sh](../../profiles/type_home-dev-linux/post-dotfiles/shell-extras.sh) が WezTerm の特定のコミットからスクリプトを取得する。取得したファイルの SHA-256 が指定値と一致した場合に配置する。配置済みのファイルが指定値と一致する場合は再取得しない。更新するときはコミットと SHA-256 を同時に変更する。

自宅の Linux と WSL2 では `dot apply` の実行時に取得する。仕事用の WSL2 では取得済みのファイルがある場合だけ読み込む。

## 配置と読み込み

スクリプトは `~/.config/wezterm/shell-integration.sh` へ配置する。読み込みの記述は `~/.config/bash/rc.d/90-wezterm.bashrc` へ置く。番号を 90 とするのは、スクリプトが `PROMPT_COMMAND` を書き換えるため、他の初期化より後に読み込む必要があるためである。読み込みの経路は、[bash の設定](bash.md) を参照。

スクリプトは、bash と zsh 以外のシェル、非対話のシェル、および `TERM` が `linux` または `dumb` である端末では何も行わずに終了する。

## 端末へ通知する内容

スクリプトがプロンプトの表示ごとに送出する制御列と、その内容を、以下にまとめる。

| 制御列 | 内容 | 無効にする環境変数 |
| --- | --- | --- |
| OSC 7 | カレントディレクトリ | `WEZTERM_SHELL_SKIP_CWD` |
| OSC 133 | プロンプト、入力、出力の範囲を示すセマンティックゾーン | `WEZTERM_SHELL_SKIP_SEMANTIC_ZONES` |
| OSC 1337 SetUserVar | ユーザ名、ホスト名、実行中のコマンド名、tmux の内側かどうか | `WEZTERM_SHELL_SKIP_USER_VARS` |

いずれの環境変数も、値を `1` として設定すると対応する通知を行わない。`WEZTERM_SHELL_SKIP_ALL` を `1` とすると、スクリプトは何も行わずに終了する。

> [!NOTE]
> ユーザ変数の通知は、tmux の内側では DCS で包んだうえで送出する。tmux がこれを外側の端末へ渡すよう、tmux の設定は `allow-passthrough` を有効にしている。設定の内容は、[tmux の設定](tmux.md) を参照。
