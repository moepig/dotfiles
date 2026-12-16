#!/usr/bin/env bash
set -euo pipefail

source_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mise"
config="$config_dir/config.toml"
mise="$HOME/.local/bin/mise"

if [[ ! -x "$mise" ]]; then
    echo '先に mise を ~/.local/bin/mise に導入してください。' >&2
    exit 1
fi

mkdir -p "$HOME/src" "$HOME/work" "$config_dir"
if [[ ! "$config" -ef "$source_dir/config.toml" ]]; then
    ln -sT "$source_dir/config.toml" "$config"
fi

cd "$HOME"
"$mise" install
