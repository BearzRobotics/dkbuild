#!/bin/sh
# dkde-term: screenshots after F10 and after Esc, to see what has the keyboard.
set -eu
K="python3 /root/kbd.py"
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
E="env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS"
rm -f /tmp/fk3-*
su test -s /bin/sh -c "cd /tmp; $E setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk3-dkde 30 >/dev/null 2>&1 &"
python3 /root/kbd.py chvt 7; sleep 5
su test -s /bin/sh -c "$E grim -s 0.5 /tmp/fk3-0.png"
$K keys text:a f10 sleep:1
su test -s /bin/sh -c "$E grim -s 0.5 /tmp/fk3-1.png"
$K keys esc sleep:1
su test -s /bin/sh -c "$E grim -s 0.5 /tmp/fk3-2.png"
$K keys text:b esc sleep:0.5 esc sleep:0.5 text:c
su test -s /bin/sh -c "$E grim -s 0.5 /tmp/fk3-3.png"
while [ ! -s /tmp/fk3-dkde ]; do sleep 2; done
cat /tmp/fk3-dkde
