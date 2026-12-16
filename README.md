# dotfiles

本ドキュメントは、リポジトリが管理する範囲、2 つの層の役割、およびディレクトリとファイルの配置を示す。

5 つの環境のホームディレクトリを管理する。自宅の開発用マシンの Linux、WSL2、Windows と、仕事用マシンの WSL2、Windows である。

管理は 2 つの層に分かれる。mise 層は [mise](https://mise.jdx.dev/) と apt でパッケージを導入し、chezmoi 層は [chezmoi](https://www.chezmoi.io/) で設定ファイルを配置する。mise 層の適用先は home-dev-linux と home-dev-wsl2 であり、chezmoi 層は 5 つの環境すべてを適用先とする。

層の境界と環境ごとの適用内容は、[概要](docs/overview.md) を参照。

## リポジトリ構成

ディレクトリとファイルの配置は次のとおりである。

```
.
├── .gitattributes                作業ツリーの改行コードを LF に固定
├── README.md
├── docs/
│   └── overview.md               層の境界と、環境ごとに適用する内容
├── mise/                         自宅の Linux、WSL2 用のツール
│   ├── config.toml               ツールとバージョンの指定
│   ├── setup.sh                  グローバル設定の登録とツールの導入
│   └── README.md                 導入と更新の手順
└── chezmoi/                      設定ファイルの配置
    ├── run_chezmoi.ps1           エントリポイント (Windows)
    ├── run_chezmoi.sh            エントリポイント (Linux、WSL2)
    ├── init.ps1                  profile を対話的に選ぶ入口 (Windows)
    ├── init.sh                   profile を対話的に選ぶ入口 (Linux、WSL2)
    ├── apply.ps1                 適用の対象を対話的に選ぶ入口 (Windows)
    ├── apply.sh                  適用の対象を対話的に選ぶ入口 (Linux、WSL2)
    ├── chezmoi.toml              chezmoi へ渡す設定
    ├── elements/                 適用の選択の単位
    │   └── <element 名>/
    │       ├── element.json      element の宣言
    │       ├── README.md         管理する設定の内容
    │       └── home/             chezmoi のソースディレクトリ
    ├── profiles/                 環境ごとの element の組み合わせ
    │   └── <profile 名>.json
    └── docs/
        ├── usage/                手順のドキュメント
        └── development/          構造と、定義を追加する手順
```

## ドキュメント

用途ごとのドキュメントを、以下にまとめる。

| 用途 | ドキュメント |
| --- | --- |
| 層の境界と、環境ごとに適用する内容 | [docs/overview.md](docs/overview.md) |
| ツールの導入と更新 | [mise/README.md](mise/README.md) |
| WSL2 起動時の自動更新と未使用バージョンの削除 | [mise element](chezmoi/elements/mise/README.md) |
| chezmoi 層の導入と profile の確定 | [chezmoi/docs/usage/setup.md](chezmoi/docs/usage/setup.md) |
| runner の呼び出しと実行結果の読み方 | [chezmoi/docs/usage/run.md](chezmoi/docs/usage/run.md) |
| element ごとの設定の内容 | 各 element の `README.md` ([chezmoi/elements/](chezmoi/elements/)) |
| chezmoi 層の構造 | [chezmoi/docs/development/architecture.md](chezmoi/docs/development/architecture.md) |
| element と profile の追加手順 | [chezmoi/docs/development/add_element.md](chezmoi/docs/development/add_element.md) |
