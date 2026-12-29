#!/bin/sh
# dkde-term: a full-size picture of the title bar before and after F10, to see which widget has the keyboard.
set -eu
K="python3 /root/kbd.py"
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
E="env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS"
install -m 755 /root/cap.py /tmp/fk-cap.py
su test -s /bin/sh -c "cd /tmp; $E setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk6-dkde 20 >/dev/null 2>&1 &"
$K chvt 7; sleep 5
su test -s /bin/sh -c "$E grim -g '40,40 920x60' /tmp/fk6-0.png"
$K keys f10 sleep:1
su test -s /bin/sh -c "$E grim -g '40,40 920x60' /tmp/fk6-1.png"
$K keys tab sleep:1
su test -s /bin/sh -c "$E grim -g '40,40 920x60' /tmp/fk6-2.png"
while [ ! -s /tmp/fk6-dkde ]; do sleep 1; done
cat /tmp/fk6-dkde
