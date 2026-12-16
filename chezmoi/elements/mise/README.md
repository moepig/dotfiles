# mise

home-dev-linux と home-dev-wsl2 で、Bash の起動時に mise を有効にする。ツールの自動更新と未使用バージョンの削除は home-dev-wsl2 でのみ実行する。事前に [開発ツールの導入](../../../mise/README.md) を済ませておく。

## Bash での有効化

[bash element](../bash/README.md) が読み込む `~/.config/bash/rc.d/20-mise.bashrc` で `~/.local/bin/mise activate bash` の出力を評価する。

## WSL2 での自動更新

WSL2 では、systemd のユーザーマネージャーが起動した直後に `mise-upgrade.timer` が `mise-upgrade.service` を一度起動する。最初のログインでユーザーマネージャーが起動する環境では、初回ログイン直後に実行する。同じセッションでターミナルを開くたびに更新することはない。

サービスは `mise upgrade --global --no-prune --yes` を実行し、[グローバル設定](../../../mise/config.toml) の更新範囲と公開後の待機期間に従う。更新が正常に終了すると、同じサービスが続けて `mise prune --tools --yes` を実行する。更新に失敗した場合は削除を見送る。

更新と削除の履歴は `journalctl --user -u mise-upgrade.service` で確認できる。次回のユーザーマネージャー起動まで、実行済みのタイマーには次回実行日時が表示されない。

## 未使用バージョンの削除

[削除対象](https://mise.jdx.dev/cli/prune.html) は、ユーザーの mise が追跡する設定などから参照されていないツールのバージョンである。手動で導入しただけのバージョンも対象になる。残したいバージョンは設定に記載し、対象のディレクトリで mise に読み込ませる。

削除候補は `mise prune --tools --dry-run` で確認できる。

profile から mise を外してもタイマーは残る。自動更新と削除を停止するには `systemctl --user disable --now mise-upgrade.timer` を実行する。
