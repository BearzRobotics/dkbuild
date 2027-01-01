#!/bin/sh
# Watch a running world (the dkbuild-world dinit service, contrib/worldloop.dksh) for build failures.
# Waits until the world logs a failure line not reported before, or the loop stops; prints them and exits 0.
# Run it again after each report (fix, commit, `dkbuild enqueue NAME`, watch again).
#
#     contrib/build-server/watch-failures.sh          wait for the next new failure
#     contrib/build-server/watch-failures.sh init     mark every failure logged so far as seen, then exit
#
# Only world logs from the newest one when it starts are read (work/world<n>.log, n >= the newest n). Each failure
# line is keyed by its log and counted (uniq -c), so a package that fails again, or fails in a new world log after the
# loop restarts, is new. What was reported is kept in $DKBUILD_WATCH_SEEN (default
# ${XDG_STATE_HOME:-$HOME/.local/state}/dkbuild/watch-seen.txt), outside the tree's build outputs.
# A report says when the failed run ended, not which recipe it built: a run that started before a fix was committed
# fails the old way (compare `git log -1 --format=%cd` with the log's time).

set -eu
T=$(cd "$(dirname "$0")/../.." && pwd)
W="$T/work"
SEEN=${DKBUILD_WATCH_SEEN:-${XDG_STATE_HOME:-$HOME/.local/state}/dkbuild/watch-seen.txt}
mkdir -p "$(dirname "$SEEN")"
touch "$SEEN"
first=$(find "$W/" -maxdepth 1 -name 'world*.log' | sed -n 's|.*/world\([0-9][0-9]*\)\.log$|\1|p' | sort -n | tail -1)
[ -n "$first" ] || { echo "no world log in $W" >&2; exit 1; }

# "world<n>: <count> <line>" for each failure line of each log from $first on
counted() {
    for f in "$W"/world[0-9]*.log; do
        n=${f##*/world}; n=${n%.log}
        [ "$n" -ge "$first" ] || continue
        sed 's/\x1b\[[0-9;]*m//g' "$f" |
            grep -a -E '^error: .* failed; log:|^[0-9]+ failed: |^error: .*but the release is still r' |
            sort | uniq -c | sed "s/^ */world$n: /"
    done
}
fails() { counted | grep -v -x -F -f "$SEEN" || true; }

if [ "${1:-}" = init ]; then counted > "$SEEN"; cat "$SEEN"; exit 0; fi
while :; do
    new=$(fails)
    if [ -n "$new" ]; then
        # let a burst of failures (--keep-going) arrive together
        sleep 120; new=$(fails)
        printf '%s\n' "$new" >> "$SEEN"; echo "NEW FAILURES:"; printf '%s\n' "$new"; exit 0
    fi
    if ! pgrep -f worldloop.dksh >/dev/null; then echo "WORLDLOOP STOPPED"; tail -3 "$W/worldloop.log"; exit 0; fi
    sleep 60
done
