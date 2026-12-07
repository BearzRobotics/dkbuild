#!/bin/sh
# Checks the filesystems of /etc/fstab that have a number in the last column (-A), not the root (-R: rootfscheck did it),
# not what is mounted (-M) or is not going to be (noauto). fsck's status 1 means it repaired something: that is not a
# failure (a FAT /boot/efi that was not unmounted cleanly gives it).
/sbin/fsck -A -R -M -C -a -t noopts=noauto
rc=$?
[ "$rc" -le 1 ]
