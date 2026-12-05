#!/bin/sh
# Builds recipes in stage 2 (--stage2) in a throwaway tree, so the main repo is never written:
#   tests/stage2-try.sh NAME...
# The tree (/mnt/dkbuild/stage2-try, next to the repo so hard links work) shares the recipes, sources, keys and rootfs of
# this checkout; its repo/ holds hard links of every package except NAME's own. Needs rootfs/stage2 and a signing key.
set -u
cd "$(dirname "$0")/.." || exit 1
. tests/lib.sh
[ -d rootfs/stage2 ] || { echo "error: no rootfs/stage2 (see images/stage2-root.toml)" >&2; exit 1; }
[ $# -gt 0 ] || { echo "usage: $0 NAME..." >&2; exit 2; }
main=$(cd repo/x86_64 && pwd -P)
T=$(dirname "$(dirname "$main")")/stage2-try
rm -rf "$T"
mkdir -p "$T/repo/x86_64"
for l in packages cache rootfs profiles; do ln -sfn "$(pwd -P)/$l" "$T/$l"; done
mkdir -p "$T/keys" "$T/work" "$T/logs"
testkey "$T"; TEST_KEY="$T/signing.rsa"
cp keys/*.pub "$T/keys/"
# *.dkhash: what each package was built from, so the dependencies count as built and only NAME is built
for f in "$main"/*.apk "$main"/Packages.adb "$main"/*.dkhash; do
    b=${f##*/}
    skip=0
    for n in "$@"; do case $b in "$n"-[0-9]*|"$n"-libs-[0-9]*|"$n"-devel-[0-9]*|"$n"-static-[0-9]*|"$n"-doc-[0-9]*) skip=1 ;; esac; done
    for n in "$@"; do [ "$b" = "$n.dkhash" ] && skip=1; done
    [ $skip = 0 ] && ln "$f" "$T/repo/x86_64/$b"
done
rc=0
for n in "$@"; do
    if ./zig-out/bin/dkbuild --tree "$T" pkg --stage2 --key "$TEST_KEY" "$n" > "$T/$n.out" 2>&1; then echo "ok:   $n"
    else echo "FAIL: $n   (log: $T/logs/x86_64/, output: $T/$n.out)"; rc=1; fi
done
exit $rc
