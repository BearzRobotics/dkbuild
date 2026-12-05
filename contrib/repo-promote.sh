#!/bin/sh
# Copy packages from the unstable repository to the stable one (a maintainer decision; dkbuild never does this).
#   contrib/repo-promote.sh UNSTABLE_REPO_DIR STABLE_REPO_DIR NAME...
# For NAME and each of its subpackages (NAME-doc, NAME-devel ...) copies the newest .apk. Never deletes from stable.
# The stable index must be rebuilt and signed afterwards (`dkbuild --tree STABLE_TREE reindex`, not written yet:
# docs/repositories.md).
set -eu
[ $# -ge 3 ] || { echo "usage: $0 UNSTABLE_REPO_DIR STABLE_REPO_DIR NAME..." >&2; exit 2; }
from=$1 to=$2
shift 2
[ -d "$from" ] && [ -d "$to" ] || { echo "error: both directories must exist" >&2; exit 1; }
for n in "$@"; do
    # package names that start with NAME: the file name minus -<version>-r<release>.apk
    names=$(for f in "$from/$n"-[0-9]*.apk "$from/$n"-*.apk; do
        [ -e "$f" ] || continue
        b=${f##*/}
        echo "${b%.apk}" | sed -E 's/-[0-9][^-]*-r[0-9]+$//'
    done | sort -u | awk -v n="$n" '$0 == n || $0 ~ ("^" n "-(doc|devel|static|libs|dev|bash-completion|zsh-completion|fish-completion|lang|openrc|systemd|dinit)$")')
    [ -n "$names" ] || { echo "warning: nothing named $n in $from" >&2; continue; }
    for p in $names; do
        newest=$(for f in "$from/$p"-[0-9]*.apk; do [ -e "$f" ] && echo "${f##*/}"; done | sort -V | tail -n 1)
        [ -n "$newest" ] || continue
        if [ -e "$to/$newest" ]; then echo "already in stable: $newest"; else cp -p "$from/$newest" "$to/$newest"; echo "copied $newest"; fi
    done
done
echo "now rebuild and sign the stable index"
