#!/bin/sh
set -eu

if git.exe credential-manager --version </dev/null >/dev/null 2>&1; then
    exec git.exe credential-manager "$@"
fi
exec git.exe credential-manager-core "$@"
