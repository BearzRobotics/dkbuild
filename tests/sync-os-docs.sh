#!/bin/sh
# docs/os/*.md is the text; packages/f/fenriros-doc/files/ holds the copy the package installs (/usr/share/doc/fenriros).
#   tests/sync-os-docs.sh          copy docs/os into the package (run it after editing a page)
#   tests/sync-os-docs.sh --check  fail (status 1) when they differ: the package would ship old text
set -eu
cd "$(dirname "$0")/.."
src=docs/os
dst=packages/f/fenriros-doc/files
if [ "${1:-}" = "--check" ]; then
    status=0
    for f in "$src"/*.md; do
        cmp -s "$f" "$dst/$(basename "$f")" || { echo "differs or missing in the package: $(basename "$f")"; status=1; }
    done
    for f in "$dst"/*.md; do
        [ -e "$src/$(basename "$f")" ] || { echo "in the package but not in docs/os: $(basename "$f")"; status=1; }
    done
    [ "$status" = 0 ] && echo "docs/os and packages/f/fenriros-doc/files are the same"
    exit "$status"
fi
mkdir -p "$dst"
rm -f "$dst"/*.md
cp "$src"/*.md "$dst"/
set -- "$dst"/*.md
echo "copied $# pages to $dst"
