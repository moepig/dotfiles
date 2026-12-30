# Git のグローバル設定

自宅用の 3 環境では、mise が [共通設定](../dotfiles/git/common.gitconfig) を `~/.config/git/common.gitconfig` に、環境別の設定を `~/.gitconfig` にコピーする。各環境の `~/.gitconfig` は `include.path` で共通のユーザー名とメールアドレスを読み込む。

## HTTPS 認証の準備

| 環境 | 認証ヘルパー | 準備 |
| --- | --- | --- |
| [home-dev-linux](../dotfiles/git-linux/.gitconfig) | Linux 版 Git Credential Manager (GCM) | [GCM の Linux 向け手順](https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/install.md#linux) で導入し、`git credential-manager --version` で確認する |
| [home-dev-wsl2](../dotfiles/git-wsl2/.gitconfig) | Windows 版 GCM | Windows に [GCM 付きの Git for Windows](https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/wsl.md) を導入し、WSL2 から `git.exe --version` を実行できることを確認する |
| [home-dev-win](../dotfiles/git-win/.gitconfig) | GitHub CLI | 設定の配置後に `mise install gh` で [GitHub CLI](https://cli.github.com/) を導入する。PATH に mise の shims を追加し、`gh auth status` で確認する。未認証なら `gh auth login --hostname github.com --git-protocol https` を実行する |

Linux では GitHub の認証に[デバイスコード](https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/configuration.md#credentialgithubauthmodes)を使う。端末に表示された URL を別の端末のブラウザーで開き、コードを入力する。認証情報は [Git のメモリキャッシュ](https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/credstores.md#gits-built-in-credential-cache) に既定で 15 分間保持する。

WSL2 では [呼び出し用スクリプト](../dotfiles/git-wsl2/credential-manager-wsl.sh) が `git.exe` 経由で GCM を実行する。`credential-manager` が使えない場合は旧名の `credential-manager-core` を使う。

Windows では `github.com` と `gist.github.com` の HTTPS 接続に限り、既存のヘルパー指定をリセットして `gh auth git-credential` を使う。ほかの接続先には Git for Windows のシステム設定が適用される。

## 配置後の確認

ユーザー名とメールアドレスは共通設定の読み込み結果を確認する。認証ヘルパーは接続先を指定して確認する。

```sh
git config --global --includes --get user.name
git config --global --includes --get user.email
git config --get-urlmatch credential.helper https://github.com
```

以前に `credential.helper = store` を使っていた場合、[平文で保存された認証情報](https://git-scm.com/docs/git-credential-store) は自動で移行・削除されない。`~/.git-credentials` などの認証情報ファイルは公開リポジトリに取り込まない。
