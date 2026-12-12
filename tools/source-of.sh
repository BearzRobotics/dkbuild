#!/bin/sh
# Where is a package's source? Reads the url and sha256 of each source line in the recipe and prints the file
# in cache/sources that holds it (the cache names every file by its sha256).
#
#   tools/source-of.sh NAME            list the sources of the package NAME (a part of a name lists the matches)
#   tools/source-of.sh -x DIR NAME     also unpack the unpackable ones into DIR (made if needed)
#
# Run it from anywhere; it finds the tree from its own place. Needs only sh, sed, grep and tar.
set -eu

tree=$(cd "$(dirname "$0")/.." && pwd)
cache=$tree/cache/sources
dest=

usage() {
    echo "usage: $0 [-x DIR] NAME" >&2
    exit 2
}

if [ "${1:-}" = "-x" ]; then
    [ $# -ge 3 ] || usage
    dest=$2
    shift 2
fi
[ $# -eq 1 ] || usage
name=$1

# the recipe of NAME, or every recipe whose directory name contains it
recipes=$(ls "$tree"/packages/*/"$name"/package.toml 2>/dev/null || true)
if [ -z "$recipes" ]; then
    recipes=$(find "$tree"/packages -mindepth 3 -maxdepth 3 -name package.toml -path "*$name*" | sort)
    if [ -z "$recipes" ]; then
        echo "no package named or containing '$name'" >&2
        exit 1
    fi
    echo "no package named '$name'; these contain it:"
    for r in $recipes; do
        basename "$(dirname "$r")"
    done
    exit 0
fi

for recipe in $recipes; do
    pkg=$(basename "$(dirname "$recipe")")
    echo "$pkg  ($recipe)"
    # one source per line: { url = "...", sha256 = "..." ... }
    grep -E '^[[:space:]]*\{[[:space:]]*url[[:space:]]*=' "$recipe" | while IFS= read -r line; do
        url=$(printf '%s\n' "$line" | sed -n 's/.*url[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p')
        sha=$(printf '%s\n' "$line" | sed -n 's/.*sha256[[:space:]]*=[[:space:]]*"\([0-9a-f]*\)".*/\1/p')
        file=$cache/$sha
        if [ -z "$sha" ]; then
            echo "  $url"
            echo "    (no sha256 on this line)"
        elif [ -e "$file" ]; then
            echo "  $url"
            echo "    $file"
            case $line in
            *"unpack = false"*) ;;
            *)
                if [ -n "$dest" ]; then
                    mkdir -p "$dest"
                    if tar -xf "$file" -C "$dest" 2>/dev/null; then
                        echo "    unpacked into $dest"
                    else
                        echo "    (tar could not unpack it: not an archive)"
                    fi
                fi
                ;;
            esac
        else
            echo "  $url"
            echo "    not in the cache; dkbuild fetch $pkg"
        fi
    done
done
