#!/bin/sh
# End plymouthd if it runs; a boot without a splash screen is not an error.
# the picture is only kept for a login screen to draw over; a text login needs the console back
keep=
[ -e /etc/dinit.d/boot.d/greetd ] && keep=--retain-splash
/usr/bin/plymouth --ping 2> /dev/null && /usr/bin/plymouth quit $keep
exit 0
