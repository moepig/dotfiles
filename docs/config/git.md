# Git のグローバル設定

自宅用の 3 環境では、[Linux と WSL2 用](../../dotfiles/git-linux/.gitconfig) または [Windows 用](../../dotfiles/git-win/.gitconfig) の設定を `~/.gitconfig` にコピーする。[共通設定](../../dotfiles/git/common.gitconfig) からユーザー名、メールアドレス、GitHub 認証設定を読み込む。自宅用の WSL2 では旧ヘルパーの `~/.config/git/credential-manager-wsl.sh` を削除する。

`github.com` と `gist.github.com` の HTTPS 接続では既存のヘルパー指定をリセットし、`gh auth git-credential` を使う。ほかの接続先には Git の既存の設定が適用される。

仕事用の環境では Git の設定を変更しない。

## GitHub CLI の認証

自宅用の環境では [ツールの導入](../../README.md#ツールの導入) で GitHub CLI をインストールする。Git から `gh` を呼び出せるように、シェルで mise を有効にするか、PATH に mise の shims を追加する。WSL2 ではディストリビューション内で認証する。

`gh auth status --hostname github.com` でログイン状態を確認する。未認証の場合は次のコマンドを実行する。

```sh
gh auth login --hostname github.com --git-protocol https
```

## 配置後の確認

```sh
git config --get-urlmatch credential.helper https://github.com
git config --get-urlmatch credential.helper https://gist.github.com
```

以前に `credential.helper = store` を使っていた場合、[平文で保存された認証情報](https://git-scm.com/docs/git-credential-store) は自動で移行・削除されない。`~/.git-credentials` などの認証情報ファイルは公開リポジトリに取り込まない。
