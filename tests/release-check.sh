#!/bin/sh
# Checks that must pass before a 1.0 release. Run from the checkout root.
# 1. No image points at the build machine's test repository.
if grep -n '^repositories\|^target_repositories' images/*.toml | grep -E '192\.168\.|10\.[0-9]+\.|172\.(1[6-9]|2[0-9]|3[01])\.|localhost|127\.0\.0'; then
    echo "release-check: an image still uses the local test repository (see lines above)" >&2
    exit 1
fi
echo "release-check: ok"
