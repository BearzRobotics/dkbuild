#!/bin/sh
# What Alt+P and the function keys send, with real key presses (uinput), on the Linux console (VT 8), dkconsole (VT 3)
# and dkde-term (the DKDE session on VT 7). Each key is followed by a backtick, so a key that sends nothing shows as two
# backticks in a row. Keys that change the screen (dkconsole's Shift+F1/F2/F4/F5, F11 in dkde-term, F12) come last or
# are left out; Alt+F1..F12 is a run of its own that watches which VT is shown. Run as root on the test machine;
# ROOTPW (the root password, for the dkconsole login) comes from the environment. Results in /tmp/fk-*.
set -eu
K="python3 /root/kbd.py"
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
active() { cat /sys/class/tty/tty0/active; }

main_keys() { # $1: tty, dktty or dkde
	set -- "$1" alt+p alt+shift+p ctrl+alt+p
	for n in 1 2 3 4 5 6 7 8 9 10; do
		set -- "$@" "f$n" "ctrl+f$n" "ctrl+shift+f$n"
		case "$1:$n" in dktty:[1245]) ;; *) set -- "$@" "shift+f$n" ;; esac
	done
	t=$1; shift
	args=""
	for k in "$@" shift+f11 ctrl+f11 shift+f12 ctrl+f12; do args="$args $k text:\`"; done
	case $t in
		dkde) args="$args sleep:1 f11 text:\` sleep:1 f11 text:\` sleep:1 f12 text:\` sleep:1 f12 text:\`" ;;
		*) args="$args f11 text:\` sleep:1 f12 text:\` sleep:1 f12 text:\`" ;;
	esac
	# shellcheck disable=SC2086
	$K keys $args
}

alt_fn() { # $1: the VT this terminal is on; prints which VT each Alt+Fn left shown
	for n in 1 2 3 5 6 9 10 11 12; do
		$K keys "alt+f$n" text:\`
		sleep 1
		echo "alt+f$n -> VT $(active)"
		[ "$(active)" = "tty$1" ] || { $K chvt "$1"; sleep 1; }
	done
}

rm -f /tmp/fk-tty* /tmp/fk-dktty* /tmp/fk-dkde*
install -m 755 /root/cap.py /tmp/fk-cap.py

# the Linux console, VT 8
$K onvt 8 python3 /tmp/fk-cap.py /tmp/fk-tty 90
sleep 1; $K chvt 8; sleep 1
main_keys tty
alt_fn 8 > /tmp/fk-tty.altfn
while [ ! -s /tmp/fk-tty ]; do sleep 2; done

# dkconsole, VT 3: log in as root and run the capture
$K chvt 3; sleep 1
$K keys text:root enter sleep:2 text:"$ROOTPW" enter sleep:4 text:"python3 /tmp/fk-cap.py /tmp/fk-dktty 90" enter sleep:2
main_keys dktty
alt_fn 3 > /tmp/fk-dktty.altfn
while [ ! -s /tmp/fk-dktty ]; do sleep 2; done
$K keys text:exit enter sleep:1

# dkde-term, as the session's user
su test -s /bin/sh -c "cd /tmp; env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS setsid dkde-term -e python3 /tmp/fk-cap.py /tmp/fk-dkde 90 >/dev/null 2>&1 &"
$K chvt 7; sleep 5
main_keys dkde
alt_fn 7 > /tmp/fk-dkde.altfn
while [ ! -s /tmp/fk-dkde ]; do sleep 2; done

for t in tty dktty dkde; do echo "== $t"; cat "/tmp/fk-$t"; cat "/tmp/fk-$t.altfn"; done
