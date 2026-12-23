#!/bin/sh
# The base stays small: installs `base` (and then `base` with `base-net`) into an empty root, as a simulation, from the
# built repository, and compares the packages with tests/base-closure.list. Fails when
#   - a package is in the closure and not in the list (something new crept into the base),
#   - a listed package is no longer in it (the list lies),
#   - the package count or size is over the list's `max` ceilings.
# Packages in the list's [debt] section pass but are printed: they should not be there.
# Needs the DKRescue root (its apk and sandbox), like the other tests. It reads the repository; it builds nothing.
#   tests/base-closure.sh [REPO_DIR [LIST]]     default: repo/x86_64 and tests/base-closure.list
set -u
cd "$(dirname "$0")/.." || exit 1
. tests/lib.sh
REPO=$(cd "${1:-repo/x86_64}" 2>/dev/null && pwd -P) || { echo "FAIL: no repository at ${1:-repo/x86_64}"; exit 1; }
LIST=${2:-tests/base-closure.list}
[ -f "$LIST" ] || { echo "FAIL: $LIST is missing"; exit 1; }
[ -f "$REPO/Packages.adb" ] || { echo "FAIL: $REPO/Packages.adb is missing"; exit 1; }
mkdir -p work
W=$(mktemp -d "$PWD/work/bc.XXXXXX") || exit 1
trap 'rm -rf "$W"' EXIT

# simulate DIR PACKAGE...: apk's plan for adding the packages to an empty root; writes DIR/plan, and DIR/names, DIR/mib, DIR/count.
simulate() {
    _d=$1; shift
    mkdir -p "$_d/root/etc/apk/keys" && cp keys/*.pub "$_d/root/etc/apk/keys/" || return 1
    # --simulate does not make the database, so an empty one is made first (the root is thrown away with $W)
    # shellcheck disable=SC2016  # the script is the sandbox shell's, it expands there
    sbrun --bind "$_d/root" /mnt --robind "$REPO" /tmp/repo -- /usr/bin/sh -c '
        a="/usr/bin/apk --root /mnt --keys-dir /mnt/etc/apk/keys --repository /tmp/repo/Packages.adb --no-network --no-interactive"
        $a add --initdb >/dev/null 2>&1 || exit 2
        $a add --simulate "$@" 2>&1' sh "$@" > "$_d/plan" || { cat "$_d/plan"; return 1; }
    sed -n 's/^( *[0-9]*\/[0-9]*) Installing \([^ ]*\) (.*/\1/p' "$_d/plan" | sort > "$_d/names"
    sed -n 's/^OK: \([0-9][0-9]*\)\(\.[0-9]*\)\{0,1\} MiB in [0-9]* packages$/\1/p' "$_d/plan" > "$_d/mib"
    [ -s "$_d/names" ] && [ -s "$_d/mib" ] || { cat "$_d/plan"; echo "FAIL: could not read apk's plan for $*"; return 1; }
    wc -l < "$_d/names" | tr -d ' ' > "$_d/count"
}

# section NAME: the package names under [NAME] in the list, sorted
section() {
    awk -v s="[$1]" '{ sub(/#.*/, "") } $1 ~ /^\[/ { cur = $1; next } NF && cur == s { print $1 }' "$LIST" | sort
}
# ceiling NAME: the number after `max NAME`
ceiling() { awk '{ sub(/#.*/, "") } $1 == "max" && $2 == "'"$1"'" { print $3 }' "$LIST"; }

simulate "$W/b" base || exit 1
simulate "$W/n" base base-net || exit 1
comm -13 "$W/b/names" "$W/n/names" > "$W/n/extra"

section base > "$W/l-base"; section debt > "$W/l-debt"; section base-net > "$W/l-net"
sort -u "$W/l-base" "$W/l-debt" > "$W/l-allowed"
status=0

unknown() { # WHAT CLOSURE ALLOWED: fail for what is in CLOSURE and not ALLOWED, and for the reverse
    _new=$(comm -23 "$2" "$3"); _gone=$(comm -13 "$2" "$3")
    [ -z "$_new" ] || { echo "FAIL: in $1 and not in $LIST (add it with its reason, or stop pulling it in):"; echo "$_new" | sed 's/^/    /'; status=1; }
    [ -z "$_gone" ] || { echo "FAIL: in $LIST and no longer in $1 (remove it from the list):"; echo "$_gone" | sed 's/^/    /'; status=1; }
}
unknown "base's closure" "$W/b/names" "$W/l-allowed"
unknown "base-net's additions" "$W/n/extra" "$W/l-net"

over() { # WHAT VALUE CEILING
    [ -n "$3" ] || { echo "FAIL: $LIST has no 'max $1' line"; status=1; return; }
    [ "$2" -le "$3" ] || { echo "FAIL: $1 is $2, over the ceiling of $3"; status=1; }
}
over base-packages "$(cat "$W/b/count")" "$(ceiling base-packages)"
over base-size-mib "$(cat "$W/b/mib")" "$(ceiling base-size-mib)"
over net-packages "$(wc -l < "$W/n/extra" | tr -d ' ')" "$(ceiling net-packages)"
over net-size-mib "$(cat "$W/n/mib")" "$(ceiling net-size-mib)"

debt=$(comm -12 "$W/b/names" "$W/l-debt" | tr '\n' ' ')
[ -z "$debt" ] || echo "note: in the base but should not be (the [debt] section): $debt"
[ "$status" = 0 ] || exit 1
echo "ok: base is $(cat "$W/b/count") packages, $(cat "$W/b/mib") MiB; with base-net $(cat "$W/n/count") packages, $(cat "$W/n/mib") MiB; every one is in $LIST"
