# mise

home-dev-linux と home-dev-wsl2 で、Bash の起動時に mise を有効にする。mise 本体と開発ツールの自動更新、未使用バージョンの削除は home-dev-wsl2 でのみ実行する。事前に [開発ツールの導入](tools.md) を済ませておく。

## Bash での有効化

[Bash の初期化ファイル](bash.md) が読み込む `~/.config/bash/rc.d/20-mise.bashrc` で `~/.local/bin/mise activate bash` の出力を評価する。

## WSL2 での自動更新

WSL2 では、systemd のユーザーマネージャーが起動した直後に `mise-upgrade.timer` が `mise-upgrade.service` を一度起動する。最初のログインでユーザーマネージャーが起動する環境では、初回ログイン直後に実行する。同じセッションでターミナルを開くたびに更新することはない。

[mise-upgrade.service](../dotfiles/systemd/mise-upgrade.service) は次の順に処理を実行する。各コマンドが成功した場合にのみ次の処理に進む。mise 本体と開発ツールの更新には、[グローバル設定](../bootstrap/tools.toml) の公開後の待機期間を適用する。

1. `mise self-update --yes --no-plugins` で mise 本体を更新する。プラグインは更新対象から除く。
2. `mise upgrade --global --no-prune --yes` でグローバル設定に従って開発ツールを更新する。
3. `mise prune --tools --yes` で開発ツールの未使用バージョンを削除する。

更新と削除の履歴は `journalctl --user -u mise-upgrade.service` で確認できる。次回のユーザーマネージャー起動まで、実行済みのタイマーには次回実行日時が表示されない。

## 未使用バージョンの削除

[削除対象](https://mise.jdx.dev/cli/prune.html) は、ユーザーの mise が追跡する設定などから参照されていないツールのバージョンである。手動で導入しただけのバージョンも対象になる。残したいバージョンは設定に記載し、対象のディレクトリで mise に読み込ませる。

削除候補は `mise prune --tools --dry-run` で確認できる。

自宅用の開発ツールの設定へのリンクを外すと、サービスの起動条件を満たさなくなる。自動更新と削除を停止するには `systemctl --user disable --now mise-upgrade.timer` を実行する。
