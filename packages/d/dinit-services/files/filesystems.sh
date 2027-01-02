#!/bin/sh
export PATH=/usr/bin:/usr/sbin:/bin:/sbin

set -e

if [ "$1" != "stop" ]; then

  echo "Mounting auxillary filesystems...."
  # --onlyonce: what is already mounted from the same source at the same place is left alone, without an error
  mount --onlyonce -avt noproc,nonfs
  # the swap lines of /etc/fstab (dkinstaller writes them for a swap partition): one that fails is reported, not fatal
  swapon -a || echo "swapon -a failed; the boot goes on without that swap"

fi;
