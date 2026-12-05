#!/bin/sh
# Checks that must pass before a 1.0 release. Run from the checkout root.
# 1. No image points at the build machine's test repository (a private or local address).
set -u
cd "$(dirname "$0")/.." || exit 1
set -- images/*.toml
[ -e "$1" ] || { echo "release-check: no images/*.toml found" >&2; exit 1; }
if grep -nE '^[[:space:]]*(target_)?repositories' "$@" | grep -E '://(192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[01])\.|localhost|127\.)'; then
    echo "release-check: an image still uses the local test repository (see lines above)" >&2
    exit 1
fi
echo "release-check: ok"
