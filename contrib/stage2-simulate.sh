#!/bin/sh
# Stage 2 pre-sweep that builds nothing: for each recipe, `apk add --simulate` of what a stage 2 build installs (hostdeps,
# builddeps, and checkdeps when the recipe runs a check) into rootfs/stage2, from repo/ alone. It finds dependencies that
# are not in repo/, conflicts between them, and names nobody provides. It cannot find a FORGOTTEN dependency (that needs the
# build: `dkbuild pkg --stage2`, tests/stage2-try.sh).
#   contrib/stage2-simulate.sh [NAME...]      all recipes, or these
# Writes work/stage2-simulate.txt (one block per failing recipe) and prints a summary. Needs rootfs/stage2, python3 and
# unshare with user namespaces. Changes nothing but two empty mount points in rootfs/stage2 (dkrepo, dkkeys).
set -u
cd "$(dirname "$0")/.." || exit 1
R=$(pwd -P)/rootfs/stage2
[ -x "$R/usr/bin/apk" ] || { echo "error: no rootfs/stage2 (see images/stage2-root.toml)" >&2; exit 1; }
[ -f repo/x86_64/Packages.adb ] || { echo "error: no repo/x86_64/Packages.adb" >&2; exit 1; }
mkdir -p work "$R/dkrepo" "$R/dkkeys"
LIST=work/stage2-simulate.list
OUT=work/stage2-simulate.txt
python3 -I - "$@" > "$LIST" <<'PY'
import sys, glob, tomllib
want = set(sys.argv[1:])
for f in sorted(glob.glob("packages/*/*/package.toml")):
    try:
        r = tomllib.load(open(f, "rb"))
    except Exception:
        continue
    n = r.get("name")
    if not n or (want and n not in want) or "x86_64" not in r.get("archs", ["x86_64"]):
        continue
    if "selfhost" in r.get("options", []):
        continue
    deps = list(r.get("hostdeps", [])) + list(r.get("builddeps", []))
    if "check" in r and "!check" not in r.get("options", []):
        deps += list(r.get("checkdeps", []))
    deps = [d for d in deps if not d.endswith("-bootstrap") and not any(c in d for c in " '\"")]
    print(n + "\t" + " ".join(deps))
PY
: > "$OUT"
# one namespace for the whole sweep: the repository and keys are bound in, apk runs in the stage 2 root
# shellcheck disable=SC2016 # the script text is for the inner shell
unshare -Urm sh -c '
    R=$1; LIST=$2; OUT=$3
    mount --bind "$PWD/repo/x86_64" "$R/dkrepo" && mount --bind "$PWD/keys" "$R/dkkeys" || exit 1
    total=0; bad=0
    while IFS="	" read -r name deps; do
        total=$((total + 1))
        [ -n "$deps" ] || continue
        # shellcheck disable=SC2086 # the names are separate words
        res=$(chroot "$R" /usr/bin/apk --no-network --no-progress --no-cache --repositories-file /dev/null --repository /dkrepo/Packages.adb --keys-dir /dkkeys add --simulate $deps 2>&1) && continue
        bad=$((bad + 1))
        printf "== %s\n%s\n\n" "$name" "$(printf "%s\n" "$res" | grep -v "^(" | head -8)" >> "$OUT"
    done < "$LIST"
    echo "$total recipe(s) looked at, $bad with dependencies apk cannot install; details in $OUT"
' sh "$R" "$LIST" "$OUT"
