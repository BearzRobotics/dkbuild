#!/bin/sh
# zram swap: start makes /dev/zramN, half of the RAM, zstd, priority 100; stop takes it away again.
case "${1:-}" in
start)
    # swap that is already on (a partition, a file) is the person's choice: leave it
    [ -z "$(swapon --noheadings --show=NAME 2>/dev/null)" ] || exit 0
    modprobe zram 2>/dev/null || [ -e /sys/class/zram-control ] || exit 0
    mem_kb=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
    [ -n "$mem_kb" ] || exit 0
    size_kb=$((mem_kb / 2))
    [ "$size_kb" -le 16777216 ] || size_kb=16777216
    dev=$(zramctl --find --size "${size_kb}KiB" --algorithm zstd 2>/dev/null) || exit 0
    mkswap "$dev" >/dev/null 2>&1 && swapon --priority 100 "$dev"
    # zram needs no read-ahead of neighbouring pages
    [ -w /proc/sys/vm/page-cluster ] && echo 0 > /proc/sys/vm/page-cluster
    ;;
stop)
    for dev in $(swapon --noheadings --show=NAME 2>/dev/null | grep '^/dev/zram'); do
        swapoff "$dev" 2>/dev/null
        zramctl --reset "$dev" 2>/dev/null
    done
    ;;
*) echo "usage: $0 start|stop" >&2; exit 1 ;;
esac
exit 0
