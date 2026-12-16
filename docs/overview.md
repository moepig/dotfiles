# 概要

本ドキュメントは、mise 層と chezmoi 層の境界、環境ごとに適用する内容、および管理対象の所在を扱う。

## 層の境界

管理は 2 つの層に分かれる。層ごとの役割を、以下にまとめる。

| 層 | 用いるツール | 管理する対象 | 適用の結果 |
| --- | --- | --- | --- |
| mise | mise と apt | 開発ツールと OS パッケージの導入 | 自宅の Linux と WSL2 で同じバージョンの開発ツールを使える |
| chezmoi | chezmoi | 設定ファイルの配置 | ホームディレクトリへ実ファイルを書き込む |

境界は次の規則で定める。

- パッケージの導入は mise 層が行う
- ホームディレクトリへの設定ファイルの配置は chezmoi 層が行う
- 上流が配布するスクリプトのように、リポジトリで内容を持たないものも chezmoi 層が取得して配置する

mise のグローバル設定は、chezmoi の導入に先立って [setup.sh](../mise/setup.sh) がリポジトリ内の設定ファイルへリンクする。

## 環境ごとの適用

環境ごとの対応を、以下にまとめる。

| 環境 | mise 層の設定 | chezmoi 層の profile |
| --- | --- | --- |
| 自宅の開発用マシンの Linux | [config.toml](../mise/config.toml) | `home-dev-linux` |
| 自宅の開発用マシンの WSL2 | [config.toml](../mise/config.toml) | `home-dev-wsl2` |
| 自宅の開発用マシンの Windows | 適用しない | `home-dev-win` |
| 仕事用マシンの WSL2 | 適用しない | `work-wsl2` |
| 仕事用マシンの Windows | 適用しない | `work-win` |

mise 層の適用先は home-dev-linux と home-dev-wsl2 である。他の 3 つの環境では、パッケージの導入を本リポジトリが管理しない。

> [!IMPORTANT]
> home-dev-linux と home-dev-wsl2 では、chezmoi 層が用いる chezmoi と jq を mise 層が導入する。適用の順序は mise 層、chezmoi 層とすること。

## 配置される設定ファイル

配置の単位は element である。element ごとの適用先と設定の内容は、`chezmoi/elements/<element 名>/README.md` に置く。

定義されている element と、profile がどの element を選ぶかは、`run_chezmoi.ps1` と `run_chezmoi.sh` の一覧表示で確認する。読み方は、[実行](../chezmoi/docs/usage/run.md) を参照。

## 開発環境の準備

[ツールの導入](../mise/README.md) では、開発ツールのほかに作業用のディレクトリ `~/src` と `~/work` を用意する。ディレクトリの内容は管理しない。
