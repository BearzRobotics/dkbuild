#!/bin/sh
# dkde-term only: does F10 open the menu (and take the keys after it)? And what Shift/Ctrl(+Shift)+F11/F12 send.
set -eu
K="python3 /root/kbd.py"
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
rm -f /tmp/fk2-dkde
su test -s /bin/sh -c "cd /tmp; env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk2-dkde 25 >/dev/null 2>&1 &"
python3 /root/kbd.py chvt 7; sleep 5
$K keys text:a\` f10 sleep:0.5 text:bcd sleep:0.5 esc sleep:0.5 text:\`e\` \
	shift+f11 text:\` ctrl+f11 text:\` ctrl+shift+f11 text:\` shift+f12 text:\` ctrl+f12 text:\` ctrl+shift+f12 text:\` \
	shift+f10 text:\` ctrl+f10 text:\` ctrl+shift+f10 text:\` text:z
while [ ! -s /tmp/fk2-dkde ]; do sleep 2; done
cat /tmp/fk2-dkde
