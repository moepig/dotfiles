#!/usr/bin/env bash
set -euo pipefail

if systemctl --user is-enabled --quiet mise-prune.timer 2>/dev/null ||
    systemctl --user is-active --quiet mise-prune.timer; then
    systemctl --user disable --now mise-prune.timer
fi
