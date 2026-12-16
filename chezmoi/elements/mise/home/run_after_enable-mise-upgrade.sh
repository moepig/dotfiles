#!/usr/bin/env bash
set -euo pipefail

systemctl --user daemon-reload
if [[ $(systemd-detect-virt) == wsl ]]; then
    systemctl --user enable --now mise-upgrade.timer
fi
