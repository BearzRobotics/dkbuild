#!/bin/sh
# dkde-term: Shift/Ctrl(+Shift)+F11/F12 (no F10 first), then Alt+P with [shortcuts] paste = "<Alt>p" in a temporary
# term.toml, with "zqpaste" on the clipboard. The user's term.toml is put back as it was (there was none).
set -eu
K="python3 /root/kbd.py"
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
E="env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS"
T=/home/test/.config/dkde/term.toml
[ ! -e "$T" ] || { echo "term.toml exists; not touching it" >&2; exit 1; }
rm -f /tmp/fk4-*
su test -s /bin/sh -c "cd /tmp; $E setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk4-a 12 >/dev/null 2>&1 &"
$K chvt 7; sleep 5
$K keys text:\` shift+f11 text:\` ctrl+f11 text:\` ctrl+shift+f11 text:\` shift+f12 text:\` ctrl+f12 text:\` ctrl+shift+f12 text:\` \
	alt+f12 text:\` alt+shift+p text:\`
while [ ! -s /tmp/fk4-a ]; do sleep 1; done
su test -s /bin/sh -c "printf '[shortcuts]\npaste = \"<Alt>p\"\n' > $T"
su test -s /bin/sh -c "$E sh -c 'printf zqpaste | wl-copy'"
su test -s /bin/sh -c "cd /tmp; $E setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk4-b 10 >/dev/null 2>&1 &"
sleep 5
$K keys text:\` alt+p text:\` ctrl+shift+v text:\`
while [ ! -s /tmp/fk4-b ]; do sleep 1; done
rm -f "$T"
cat /tmp/fk4-a /tmp/fk4-b
