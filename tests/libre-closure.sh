#!/bin/sh
# A libre image installs only free software: installs the image's package list into an empty root as a simulation, from the built
# repository, and looks every package up in licenses.json (`dkbuild licenses --json`, the verdicts of licenses.toml). Fails when
#   - a package in the closure is non-free,
#   - one is "unknown" (its licence is not reviewed yet: the claim "fully libre" cannot be made until it is),
#   - one has no row at all (a subpackage of a recipe is found by its recipe: foo-devel, foo-doc, foo-libs, foo-static, foo-dbg),
#   - apk cannot install the list from the repository.
# Needs the DKRescue root (its apk and sandbox) and python3. Reads the repository; builds nothing.
#   tests/libre-closure.sh [IMAGE.toml [REPO_DIR [licenses.json]]]    default: images/dkde-libre.toml, repo/x86_64, made now
set -u
cd "$(dirname "$0")/.." || exit 1
. tests/lib.sh
IMG=${1:-images/dkde-libre.toml}
REPO=$(cd "${2:-repo/x86_64}" 2>/dev/null && pwd -P) || { echo "FAIL: no repository at ${2:-repo/x86_64}"; exit 1; }
[ -f "$IMG" ] || { echo "FAIL: $IMG is missing"; exit 1; }
[ -f "$REPO/Packages.adb" ] || { echo "FAIL: $REPO/Packages.adb is missing"; exit 1; }
mkdir -p work
W=$(mktemp -d "$PWD/work/lc.XXXXXX") || exit 1
trap 'rm -rf "$W"' EXIT
if [ -n "${3:-}" ]; then
    cp "$3" "$W/licenses.json" || exit 1
else
    ./zig-out/bin/dkbuild licenses --json "$W/licenses.json" > /dev/null || { echo "FAIL: dkbuild licenses"; exit 1; }
fi

# the image's `packages`, and its `unwanted` (apk's !name)
python3 -I - "$IMG" "$W/args" <<'PY' || { echo "FAIL: cannot read the package list of $IMG"; exit 1; }
import sys, tomllib
with open(sys.argv[1], "rb") as f:
    d = tomllib.load(f)
args = list(d.get("packages", [])) + ["!" + n for n in d.get("unwanted", [])]
with open(sys.argv[2], "w") as f:
    f.write("\n".join(args) + "\n")
PY
mkdir -p "$W/root/etc/apk/keys" && cp keys/*.pub "$W/root/etc/apk/keys/" || exit 1
# shellcheck disable=SC2046
set -- $(cat "$W/args")
# shellcheck disable=SC2016  # the script is the sandbox shell's, it expands there
sbrun --bind "$W/root" /mnt --robind "$REPO" /tmp/repo -- /usr/bin/sh -c '
    a="/usr/bin/apk --root /mnt --keys-dir /mnt/etc/apk/keys --repository /tmp/repo/Packages.adb --no-network --no-interactive"
    $a add --initdb >/dev/null 2>&1 || exit 2
    $a add --simulate "$@" 2>&1' sh "$@" > "$W/plan" || { tail -15 "$W/plan"; echo "FAIL: apk cannot install the package list of $IMG from $REPO"; exit 1; }
sed -n 's/^( *[0-9]*\/[0-9]*) Installing \([^ ]*\) (.*/\1/p' "$W/plan" | sort > "$W/names"
[ -s "$W/names" ] || { cat "$W/plan"; echo "FAIL: could not read apk's plan"; exit 1; }

python3 -I - "$W/licenses.json" "$W/names" "$IMG" <<'PY'
import json, sys
rows = {r["package"]: r for r in json.load(open(sys.argv[1]))}
names = [n for n in open(sys.argv[2]).read().split("\n") if n]
SUF = ("-devel", "-doc", "-libs", "-static", "-dbg", "-dbg-doc", "-openrc")
def find(n):
    if n in rows:
        return rows[n]
    for s in SUF:
        if n.endswith(s) and n[: -len(s)] in rows:
            return rows[n[: -len(s)]]
    return None
bad = {"nonfree": [], "unknown": [], "none": []}
for n in names:
    r = find(n)
    if r is None:
        bad["none"].append((n, ""))
    elif r["status"] != "free":
        bad[r["status"]].append((n, r["license"] + ("  - " + r["reason"] if r["reason"] else "")))
print(f"{sys.argv[3]}: {len(names)} packages in the closure")
for k, title in (("nonfree", "NON-FREE (remove, or replace with a free package)"), ("unknown", "licence not reviewed (add a verdict to licenses.toml)"), ("none", "no row in licenses.json")):
    if bad[k]:
        print(f"\n{title}: {len(bad[k])}")
        for n, why in bad[k]:
            print(f"  {n:34} {why}")
if any(bad.values()):
    print("\nFAIL: the closure is not all free software")
    sys.exit(1)
print("ok: every package in the closure is free software")
PY
