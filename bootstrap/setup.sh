#!/usr/bin/env bash
# 自宅の Linux と WSL2 で開発ツールの設定を登録する。
set -euo pipefail

source_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
config_dir="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}"
config="$config_dir/config.toml"
tools="$source_dir/tools.toml"
legacy="${source_dir%/*}/mise/config.toml"
mise="$HOME/.local/bin/mise"
target=$(readlink "$config" || true)

# 仕事用への切り替えでは、このリポジトリが登録したリンクだけを外す。
if [[ ${1:-} == --detach ]]; then
    if [[ "$target" == "$tools" || "$target" == "$legacy" ]]; then
        unlink "$config"
    fi
    exit 0
fi

if [[ ! -x "$mise" ]]; then
    echo '先に mise を ~/.local/bin/mise に導入してください。' >&2
    exit 1
fi

mkdir -p "$HOME/src" "$HOME/work" "$config_dir"
if [[ "$target" == "$legacy" ]]; then
    ln -sfnT "$tools" "$config"
elif [[ ! "$config" -ef "$tools" ]]; then
    ln -sT "$tools" "$config"
fi

cd "$HOME"
"$mise" install
