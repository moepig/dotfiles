# 開発ツールの導入と更新

自宅の Debian 系 Linux と WSL2 では、[tools.toml](../bootstrap/tools.toml) で開発ツールのバージョンを指定する。DNS の調査に使うコマンドと X11 のクリップボード用の xclip は apt で導入する。

## 導入

1. WSL2 では systemd のユーザーサービスを利用できることを確認する。WSL2 で systemd が無効な場合は、`/etc/wsl.conf` の `[boot]` に `systemd=true` を設定し、Windows 側で `wsl --shutdown` を実行してから WSL2 を起動する。

    ```bash
    systemctl --user list-timers
    ```

2. OS パッケージと mise を導入する。

    ```bash
    sudo apt update
    sudo apt install -y curl git ca-certificates xz-utils unzip dnsutils xclip
    curl -fsSL https://mise.run | sh
    ```

3. リポジトリを取得する。取得済みの場合は手順 4 に進む。

    ```bash
    git clone https://github.com/moepig/dotfiles ~/src/dotfiles
    ```

4. 開発ツールを導入し、現在の Bash で有効にする。

    ```bash
    cd ~/src/dotfiles
    "$HOME/.local/bin/mise" trust
    ./bootstrap/setup.sh
    eval "$("$HOME/.local/bin/mise" activate bash)"
    mise ls
    ```

    [setup.sh](../bootstrap/setup.sh) は `~/src` と `~/work` を作成し、`~/.config/mise/config.toml` をリポジトリの設定ファイルへリンクする。旧配置の `mise/config.toml` を指すリンクは、新しい `bootstrap/tools.toml` へ張り替える。無関係なファイルやリンクがある場合は上書きせずに停止する。リポジトリを移動した場合は、古いリンクを外してから再実行する。

5. [設定ファイルの配置](../README.md#設定ファイルの配置) に進む。

## 更新

[tools.toml](../bootstrap/tools.toml) の `[tools]` でツールごとに更新範囲を指定する。Go は 1.27 系、Python は 3.15 系、Node.js は LTS に追従する。その他の CLI は `latest` を指定する。特定のバージョンに固定する場合は `go = "1.27.5"` のように完全なバージョン番号を書く。

`[settings]` の `minimum_release_age = "3d"` により、mise が新しいバージョンを選ぶ際は公開から 3 日経過したものを対象とする。導入済みのバージョンはこの設定の変更だけでは下がらない。

WSL2 では [起動時の自動更新](mise.md#wsl2-での自動更新) を行う。手動で更新する場合は、次のコマンドを順に実行する。開発ツールの更新候補は `mise upgrade --global --dry-run` で確認できる。

```bash
mise self-update --yes --no-plugins && mise upgrade --global --no-prune --yes
```

[tools.toml](../bootstrap/tools.toml) のバージョンを変更するか、更新済みのリポジトリを取得した後、`./bootstrap/setup.sh` を再実行する。グローバル設定はリポジトリへのリンクなので、`mise use -g` でもリポジトリの設定が変わる。

## Nix からの移行

Home Manager で導入したツールはセットアップ後も残る。新しい Bash で `type -a go tmux jq` を実行し、mise のツールが優先されることを確認する。Nix の世代や `/nix/store` は mise prune の対象外である。
