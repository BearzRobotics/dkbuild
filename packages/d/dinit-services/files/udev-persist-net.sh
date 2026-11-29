#!/bin/sh
# eudev's rule generator ties each network interface name (eth0, wlan0) to a MAC address in
# /etc/udev/rules.d/70-persistent-net.rules. While / is read-only it writes to a file under /run instead, which would
# be gone at the next boot: this adds it to the file in /etc.
PATH=/usr/bin:/usr/sbin:/bin:/sbin
name=70-persistent-net.rules
tmp=${UDEV_RUN:-/run/udev}/tmp-rules--$name
rules=${UDEV_RULES:-/etc/udev/rules.d}/$name
lock=${UDEV_RUN:-/run/udev}/.lock-$name

[ -s "$tmp" ] || exit 0
# the generator's own lock
tries=0
until mkdir "$lock" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 30 ] || { echo "udev-persist-net: cannot lock $rules" >&2; exit 1; }
    sleep 1
done
status=0
if mkdir -p "${rules%/*}" && cat "$tmp" >>"$rules"; then
    rm -f "$tmp"
else
    echo "udev-persist-net: could not write $rules" >&2
    status=1
fi
rmdir "$lock"
exit "$status"
