#!/bin/sh
# With fenriros.text on the kernel command line, drop the login manager from this boot. Nothing on disk changes, and
# `dinitctl start greetd` (or sddm) starts it later.
grep -qwF fenriros.text /proc/cmdline || exit 0
for s in greetd sddm; do
    [ -e "/etc/dinit.d/boot.d/$s" ] || continue
    dinitctl rm-dep waits-for boot "$s" && echo "text boot: no login screen (dinitctl start $s starts it)"
done
exit 0
