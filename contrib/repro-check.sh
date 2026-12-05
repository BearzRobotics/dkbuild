#!/bin/sh
# Is a package reproducible? Builds NAME again, in a throwaway tree (tests/stage2-try.sh, stage 1 like the original build, the main repo is
# never written) and compares every file of every package it makes with the one in repo/:
#   contrib/repro-check.sh NAME...
# "same" for every package means the same recipe, sources and build root give the same bytes. A package whose build root changed since it was
# built (a dependency was rebuilt later) can differ without being unreproducible: build it again right after a build to be sure.
# Slow (a full build of each NAME). Run it from the tree, not during a world run (they share nothing but hard links, but compete for CPU and memory).
set -u
cd "$(dirname "$0")/.." || exit 1
[ $# -gt 0 ] || { echo "usage: $0 NAME..." >&2; exit 2; }
DKTRY_FLAGS="" tests/stage2-try.sh "$@" || exit 1
T=$(dirname "$(dirname "$(cd repo/x86_64 && pwd -P)")")/stage2-try
rc=0
for n in "$@"; do
    # the packages the build made: its own files in the throwaway repo that are not hard links of the main repo's
    for f in "$T/repo/x86_64/$n"-[0-9]*.apk "$T/repo/x86_64/$n"-*.apk; do
        [ -e "$f" ] || continue
        b=${f##*/}
        case $b in "$n"-[0-9]* | "$n"-libs-[0-9]* | "$n"-devel-[0-9]* | "$n"-static-[0-9]* | "$n"-doc-[0-9]* | "$n"-common-[0-9]*) ;; *) continue ;; esac
        [ -e "repo/x86_64/$b" ] || { echo "new      $b (not in repo/: another release or version)"; continue; }
        python3 -I contrib/pkgcmp.py repo/x86_64 "$T/repo/x86_64" "$b" || rc=1
    done
done
exit $rc
