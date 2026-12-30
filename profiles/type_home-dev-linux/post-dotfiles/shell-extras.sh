#!/usr/bin/env bash
# WezTerm のシェル統合と tmux のプラグインを取得する。
set -euo pipefail

integration="$HOME/.config/wezterm/shell-integration.sh"
revision=76b606ec597a3c0263fa60321548637451c0a547
digest=8635895db5fd8828e6f7654e015ddb8564ccec21179d2aca627e0329edf9b408
if [[ ! -f "$integration" ]] || ! echo "$digest  $integration" | sha256sum --status -c -; then
    mkdir -p "$(dirname "$integration")"
    tmp=$(mktemp "$integration.XXXXXX")
    trap 'unlink "$tmp"' EXIT
    curl -fsSL "https://raw.githubusercontent.com/wezterm/wezterm/$revision/assets/shell-integration/wezterm.sh" -o "$tmp"
    echo "$digest  $tmp" | sha256sum -c -
    mv "$tmp" "$integration"
    trap - EXIT
fi

tmux_dir="$HOME/.config/tmux"
tpm="$tmux_dir/plugins/tpm"
if [[ ! -d "$tpm" ]]; then
    git clone https://github.com/tmux-plugins/tpm.git "$tpm"
elif [[ -d "$tpm/.git" ]] && ! find "$tpm/.git" -maxdepth 1 \( -name FETCH_HEAD -o -name HEAD \) -mmin -10080 -print -quit | grep -q .; then
    git -C "$tpm" pull --ff-only || echo 'TPM を更新できないため、取得済みの版を使います。' >&2
fi

if ! command -v tmux >/dev/null; then
    tmux_bin=$(mise which tmux)
    export PATH="${tmux_bin%/*}:$PATH"
fi

# tmux.conf の変更後、導入に成功したときだけハッシュを記録する。
stamp="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/tmux-plugins.sha256"
if [[ -x "$tpm/bin/install_plugins" && -f "$tmux_dir/tmux.conf" ]]; then
    if [[ ! -f "$stamp" ]] || ! sha256sum --status -c "$stamp"; then
        "$tpm/bin/install_plugins"
        mkdir -p "$(dirname "$stamp")"
        sha256sum "$tmux_dir/tmux.conf" > "$stamp"
    fi
fi
