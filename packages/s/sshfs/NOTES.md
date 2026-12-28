# sshfs

Imported from Chimera Linux cports: main/sshfs/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

## History (newest first)

- 3.7.7 r2 (2026-12-28): patches/no-lnr.patch is gone. Chimera's patch made the links in /usr/sbin plain `sshfs`, right
  where /usr/sbin and /usr/bin are one directory; here they are not, so mount.sshfs and mount.fuse.sshfs led nowhere
  (dktest on the test machine). Upstream's install_helper.sh makes them with GNU ln --relative (../bin/sshfs), which
  coreutils has. The install step checks that both lead somewhere. Not built.
