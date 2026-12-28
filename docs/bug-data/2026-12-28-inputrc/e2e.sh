#!/bin/sh
# End-to-end check of the inputrc results with real key presses (uinput) on the Linux console (VT 8), dkconsole (VT 3)
# and dkde-term (in the DKDE session on VT 7). Each run gets its own HOME with configuration J of rlt.py, and writes the
# command lines bash received to $HOME/log. Run as root on the test machine.
set -eu
K="python3 /root/kbd.py"
# the session bus of the DKDE session, read from its panel; ROOTPW (the root password, for the dkconsole login) comes from the environment
DBUS=$(tr '\0' '\n' < "/proc/$(pgrep -u test -x dkde-panel | head -1)/environ" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p')
: "${ROOTPW:?set ROOTPW to the root password}"
prep() { # dir owner
	rm -rf "$1"; mkdir -p "$1"; : > "$1/Foo-file"
	cat > "$1/.bashrc" <<'EOF'
PS1='PROMPT> '
HISTFILE=/dev/null
command_not_found_handle() { printf '%s\n' "$*" >> "$HOME/log"; return 127; }
printf 'TERM=%s\n' "$TERM" >> "$HOME/log"
EOF
	cat > "$1/.inputrc" <<'EOF'
$include /etc/inputrc
"\C-h": backward-kill-word
"\e[3;5~": kill-word
"\e[1;5H": beginning-of-line
"\e[1;5F": end-of-line
EOF
	chown -R "$2" "$1"
}
lines() {
	$K keys text:zqbc home text:X enter sleep:0.5 \
		text:"zq one two" ctrl+left text:X enter sleep:0.5 \
		text:"zq one two" ctrl+backspace enter sleep:0.5 \
		text:"zq one two" ctrl+a ctrl+right ctrl+delete enter sleep:0.5 \
		text:zqbc ctrl+home text:X enter sleep:0.5 \
		text:zqab f1 text:c enter sleep:0.5 \
		text:"zq Fo" tab enter sleep:0.5 \
		text:exit enter sleep:1
}

# the Linux console, VT 8: bash started on it directly (what a getty login would give)
prep /tmp/e2e-tty root
$K onvt 8 env -i HOME=/tmp/e2e-tty TERM=linux PATH=/usr/bin:/bin LANG=C.UTF-8 bash -i
sleep 1; $K chvt 8; sleep 1
lines

# dkconsole, VT 3: log in as root, start bash with that HOME
prep /tmp/e2e-dktty root
$K chvt 3; sleep 1
$K keys text:root enter sleep:2 text:"$ROOTPW" enter sleep:4 text:"env HOME=/tmp/e2e-dktty bash -i" enter sleep:2
lines
$K keys text:exit enter sleep:1

# dkde-term in the DKDE session, as its user
prep /tmp/e2e-dkde test
su test -s /bin/sh -c "cd /tmp; env WAYLAND_DISPLAY=wayland-0 XDG_RUNTIME_DIR=/tmp/dkde-runtime-1000 DBUS_SESSION_BUS_ADDRESS=$DBUS setsid dkde-term -e env HOME=/tmp/e2e-dkde bash -i >/dev/null 2>&1 &"
$K chvt 7; sleep 5
lines

for t in tty dktty dkde; do echo "== $t"; cat "/tmp/e2e-$t/log"; done
