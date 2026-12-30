#!/usr/bin/env bash
# systemd のユーザーマネージャーの起動時にツールを更新する。
set -euo pipefail

if systemctl --user is-enabled --quiet mise-prune.timer 2>/dev/null ||
    systemctl --user is-active --quiet mise-prune.timer; then
    systemctl --user disable --now mise-prune.timer
fi
systemctl --user daemon-reload
systemctl --user enable mise-upgrade.timer
