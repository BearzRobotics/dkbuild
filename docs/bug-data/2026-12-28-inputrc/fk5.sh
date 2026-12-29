#!/bin/sh
# dkconsole (VT 3): Alt+P as paste through bind-paste in root's own settings, with "zqpaste" put on the console's
# clipboard by OSC 52 (osc52 = true, in the same file). The file is removed afterwards (root had none).
# ROOTPW (the root password, for the login) comes from the environment.
set -eu
K="python3 /root/kbd.py"
C=/root/.config/dkconsole/config.toml
[ ! -e "$C" ] || { echo "$C exists; not touching it" >&2; exit 1; }
mkdir -p /root/.config/dkconsole
printf '[console]\nbind-paste = "alt+p, ctrl+shift+v, shift+insert"\nosc52 = true\n' > "$C"
cat > /tmp/fk5-run.sh <<'EOS'
printf '\033]52;c;%s\007' "$(printf zqpaste | base64)"
sleep 1
exec python3 /tmp/fk-cap.py /tmp/fk5-dktty 8
EOS
rm -f /tmp/fk5-dktty
$K chvt 3; sleep 1
$K keys text:root enter sleep:2 text:"$ROOTPW" enter sleep:4 text:"sh /tmp/fk5-run.sh" enter sleep:3 \
	text:\` alt+p text:\` ctrl+shift+v text:\`
while [ ! -s /tmp/fk5-dktty ]; do sleep 1; done
$K keys text:exit enter sleep:1
rm -f "$C" /tmp/fk5-run.sh
rmdir /root/.config/dkconsole 2>/dev/null || true
cat /tmp/fk5-dktty
