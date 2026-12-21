#!/bin/sh
# Watchdog for the world run: start it again if it died (reboot, the whole unit killed, a crash), and say so.
# Run every few minutes by the user timer worldwatch.timer (see contrib/worldwatch.service). Does nothing when:
#   - the dkworld unit is active, or something else holds work/dkbuild.lock (a pkg or world someone started by hand),
#   - work/world.hold exists (create it to stop the run on purpose: `touch work/world.hold; systemctl --user stop dkworld`),
#   - the loop ended by itself ("loop ended after pass N" is its last line: a pass with no failures).
# Every action is written to work/worldwatch.log. The memory limits are the ones docs/handoff.md names for the world run.
cd "$(dirname "$0")/.." || exit 1
log=work/worldwatch.log
say() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$log"; command -v notify-send > /dev/null 2>&1 && notify-send "dkworld" "$*" || true; }

systemctl --user is-active --quiet dkworld && exit 0
[ -e work/world.hold ] && exit 0
tail -n 1 work/worldloop.log 2> /dev/null | grep -q '^loop ended' && exit 0
# a build someone started by hand holds the lock; the loop waits for it by itself, so only start when nothing builds
flock -n work/dkbuild.lock true || exit 0
[ -d repo/x86_64/ ] || { say "repo/x86_64 is missing (disk not mounted?), not starting the world run"; exit 0; }

if systemd-run --user --unit=dkworld --collect \
    -p OOMPolicy=continue -p MemoryMax=26G -p MemorySwapMax=2G -p ManagedOOMPreference=omit \
    --working-directory="$PWD" --setenv=PATH="$PATH" "$PWD/contrib/worldloop.sh" > /dev/null 2>&1; then
    say "the world run was not running: started it again"
else
    say "the world run was not running and could not be started (see: journalctl --user -u dkworld)"
fi
