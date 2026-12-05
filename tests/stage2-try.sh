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
for f in "$main"/*.apk "$main"/Packages.adb "$main"/*.dkhash; do ln "$f" "$T/repo/x86_64/${f##*/}"; done
FLAGS=${DKTRY_FLAGS---stage2}   # DKTRY_FLAGS="" builds in stage 1 (contrib/repro-check.sh)
rc=0
for n in "$@"; do
    # NAME is built fresh: its own packages and record are unlinked (the main repo's files stay), so it is "never built"
    # and nothing it needs is rebuilt out of turn; recipes built earlier in this run are kept
    for f in "$T/repo/x86_64/$n"-[0-9]*.apk "$T/repo/x86_64/$n"-libs-[0-9]*.apk "$T/repo/x86_64/$n"-devel-[0-9]*.apk "$T/repo/x86_64/$n"-static-[0-9]*.apk "$T/repo/x86_64/$n"-doc-[0-9]*.apk "$T/repo/x86_64/$n.dkhash"; do
        [ -e "$f" ] && rm -f "$f"
    done
    # shellcheck disable=SC2086 # FLAGS is a list of options
    if ./zig-out/bin/dkbuild --tree "$T" pkg $FLAGS --key "$TEST_KEY" "$n" > "$T/$n.out" 2>&1; then echo "ok:   $n"
    else echo "FAIL: $n   (log: $T/logs/x86_64/, output: $T/$n.out)"; rc=1; fi
done
exit $rc
