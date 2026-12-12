#!/bin/sh
# Build one or more heavy packages (brave, code-oss, chromium...) alone, in a memory-limited user unit.
#     contrib/heavybuild.sh brave          (then: contrib/heavybuild.sh code-oss, after it finished)
# Why: on 2026-12-11 Brave and Code builds ran beside a world pass, the host (29 GB, 8 GB swap) ran out of memory
# and froze. Here the unit is capped at MemoryMax, below the whole RAM (no MemoryHigh: its throttling raised memory
# pressure and systemd-oomd killed the whole unit, 2026-12-11; ManagedOOMPreference=omit keeps oomd off it), so the kernel
# never has to choose among the desktop's processes. OOMPolicy=continue: only the offending process dies.
# Refuses to start while a world pass or another dkbuild holds the tree lock.
# Watch: journalctl --user -fu dkheavy ; systemctl --user stop dkheavy
cd "$(dirname "$0")/.." || exit 1
[ $# -ge 1 ] || { echo "usage: $0 package..." >&2; exit 2; }
flock -n work/dkbuild.lock true || { echo "another dkbuild (a world pass?) is working in this tree" >&2; exit 1; }
exec systemd-run --user --unit=dkheavy --collect --same-dir \
    -p OOMPolicy=continue -p MemoryMax=25G -p ManagedOOMPreference=omit -p MemorySwapMax=2G \
    --setenv=PATH="$PATH" --setenv=DKBUILD_FAST_WORK="${DKBUILD_FAST_WORK-}" \
    sh -c 'exec ./zig-out/bin/dkbuild pkg --color=always "$@" > work/heavy.log 2>&1' heavybuild "$@"
