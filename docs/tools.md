# 開発ツールの導入と更新

開発ツールとバージョンは [Linux サブ機](../profiles/home-dev-linux-sub/mise.toml)、[WSL2](../profiles/home-dev-linux-wsl2/mise.toml)、[Windows](../profiles/home-dev-win/mise.toml) の各ファイルで指定する。Linux と WSL2 では DNS の調査に使うコマンドと X11 のクリップボード用の xclip は apt で導入する。

## OS の準備

`home-dev-linux-sub` と `home-dev-linux-wsl2` では次のパッケージを用意する。mise は `~/.local/bin/mise` にインストールする。

```bash
sudo apt update
sudo apt install -y curl git ca-certificates xz-utils unzip dnsutils xclip
curl -fsSL https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
```

自動更新には systemd のユーザーサービスを使う。WSL2 で systemd が無効な場合は、`/etc/wsl.conf` の `[boot]` に `systemd=true` を設定し、Windows 側で `wsl --shutdown` を実行してから WSL2 を起動する。

[ツールの導入](../README.md#ツールの導入) を済ませてから、`mise dot apply` で tmux のプラグインと自動更新タイマーを設定する。新しい Bash セッションでツールが有効になる。

## 旧設定からの移行

`readlink ~/.config/mise/config.toml` でリンク先を確認する。このリポジトリの旧ファイル（`bootstrap/tools.toml`、`profiles/home-dev-linux/tools.toml`、`mise/config.toml`）を指している場合だけ、`unlink ~/.config/mise/config.toml` でリンクを外す。リンクを外したら、[設定ファイルを配置する](../README.md#設定ファイルの配置)。

## 更新

各環境の `mise.toml` の `[tools]` でツールごとに更新範囲を指定する。Go は 1.27 系、Python は 3.15 系、Node.js は LTS に追従する。その他の CLI は `latest` を指定する。特定のバージョンに固定する場合は `go = "1.27.5"` のように完全なバージョン番号を書く。

`[settings]` の `minimum_release_age = "3d"` により、mise が新しいバージョンを選ぶ際は公開から 3 日経過したものを対象とする。導入済みのバージョンはこの設定の変更だけでは下がらない。

Linux と WSL2 では [起動時の自動更新](config/mise.md#起動時の自動更新) を行う。手動で更新する場合は、次のコマンドを順に実行する。開発ツールの更新候補は `mise upgrade --global --dry-run` で確認できる。

```bash
mise self-update --yes --no-plugins && mise upgrade --global --no-prune --yes
```

ツール定義を変更したら、[設定の更新](../README.md#設定の更新) 後に [配置済みの定義からツールを導入する](../README.md#配置済みの定義からツールを導入する)。`mise use -g` でホーム側の定義を変更した場合は、再適用の前に[変更を取り込む](../README.md#ホーム側の変更を取り込む)。

## Nix からの移行

Home Manager で導入したツールはセットアップ後も残る。新しい Bash で `type -a go tmux jq` を実行し、mise のツールが優先されることを確認する。Nix の世代や `/nix/store` は mise prune の対象外である。
