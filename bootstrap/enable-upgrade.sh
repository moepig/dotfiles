#!/usr/bin/env bash
# WSL2 でユーザーマネージャーの起動時にツールを更新する。
set -euo pipefail
[[ $(systemd-detect-virt) == wsl ]] || exit 0

if systemctl --user is-enabled --quiet mise-prune.timer 2>/dev/null ||
    systemctl --user is-active --quiet mise-prune.timer; then
    systemctl --user disable --now mise-prune.timer
fi
systemctl --user daemon-reload
systemctl --user enable --now mise-upgrade.timer
