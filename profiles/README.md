# 環境別のツール定義

自宅用の各環境で使うツールとバージョンは `profiles/<環境名>/mise.toml` にまとめる。初回のインストールと、配置後にリポジトリの外で使うグローバル設定の両方に同じファイルを使う。ツールを追加・変更するときは、対象環境の定義だけを編集する。

## ツール定義を配置設定から分ける理由

リポジトリ直下の `mise.<環境名>.toml` に `[tools]` を書いても、`mise -E <環境名> install` でインストールできる。ただし、インストールしただけでは、リポジトリの外で使うバージョンを指定できない。また、このファイルには設定の配置先や配置後の処理も含まれる。ファイル全体をグローバル設定にすると、リポジトリ専用の配置設定までホーム側に持ち込むことになる。

そこで、ツール定義を独立した `mise.toml` にする。これにより、グローバル設定用に同じ定義をもう一度書いたり、配置時に `[tools]` だけを抽出したりする必要がなくなる。

## 導入時と配置時の読み込み方

`home-dev-linux-wsl2` では、次の順に [同じツール定義](home-dev-linux-wsl2/mise.toml) を使う。

1. `mise install -C profiles/home-dev-linux-wsl2` は指定したディレクトリの `mise.toml` を読み、設定の配置に先立って tmux などをインストールする。
2. `mise -E home-dev-linux-wsl2 dot apply` は [配置設定](../mise.home-dev-linux-wsl2.toml) に従い、ツール定義を `~/.config/mise/conf.d/moepig-tools.toml` にコピーする。配置後の処理では、導入済みの tmux を使ってプラグインを設定する。

配置後は mise がコピー先をグローバル設定として読み込む。リポジトリ側の定義を変更した場合は、先に `dot apply` でコピー先を更新する。その後は [配置済みの定義からツールを導入する](../README.md#配置済みの定義からツールを導入する)。

## 環境ごとの管理範囲

[Linux サブ機](home-dev-linux-sub/mise.toml)、[WSL2](home-dev-linux-wsl2/mise.toml)、[Windows](home-dev-win/mise.toml) の各ファイルに、その環境のツールをすべて列挙する。Linux と WSL2 で共有する配置後の処理は [type_home-dev-linux/post-dotfiles/](type_home-dev-linux/post-dotfiles/) に置く。

仕事用の環境ではアプリケーションの導入を管理しないため、ツール定義を置かない。
