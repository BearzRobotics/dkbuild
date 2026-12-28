# fuse

Imported from Chimera Linux cports: main/fuse/template.py (cports is BSD-2-Clause, Copyright (c) Chimera Linux
contributors). Needed by ntfs-3g, e2fsprogs (fuse2fs), and later flatpak and sshfs. fusermount3 is setuid root, as
upstream installs it.

## History (newest first)

- 3.18.3 r5 (2026-12-28): /usr/bin/mount.fuse leads to ../sbin/mount.fuse3. It pointed at mount.fuse3 beside it, but
  meson installs mount.fuse3 in /usr/sbin, so the link led nowhere (dktest on the test machine). Not built.
- r3: fusermount3 is setuid root (PKG-02): normal users could not make FUSE mounts.
- r2: static libraries too (in fuse-static), for fully static programs on musl.
