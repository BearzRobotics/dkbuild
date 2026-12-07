#!/bin/sh
# With SELinux, the directories elogind would make itself take /run's label and it is refused its own files, so they are
# made and labelled first. Only here, when elogind is starting: programs take /run/systemd/seats to mean that a logind
# runs, so a system that uses seatd must not get it.
[ -e /sys/fs/selinux/enforce ] || exit 0
for d in sessions users seats inhibit machines; do mkdir -p "/run/systemd/$d"; done
command -v restorecon >/dev/null 2>&1 && restorecon -RF /run/systemd
exit 0
