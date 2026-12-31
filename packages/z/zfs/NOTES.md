# zfs

OpenZFS: the ZFS filesystem and volume manager. The tools and libraries
(zfs), and the kernel modules built against linux-lts-devel in zfs-kmod-lts,
which installs itself whenever zfs and linux-lts are both installed. Prebuilt
per kernel flavor (each flavor gets its own zfs-kmod-<flavor>); only the
long-term kernel has one: OpenZFS 2.4.4 supports kernels up to 7.2 (META
Linux-Maximum), and `linux` is the current stable kernel (7.3), so there is no
zfs-kmod for it until a ZFS release supports it (master, 2.4.99, does).
The modules go to /usr/lib/modules/<release>/extra; the kernel's trigger
runs depmod. r2: kmod became kmod-lts (built against linux-lts, not linux).
Service `zfs` (dinit) imports the pools and
mounts their datasets at boot; `zed` is the event daemon.
Based on Chimera Linux cports (BSD-2-Clause): main/zfs, with its musl
strftime patch.
2.4.5 (2026-12-07, the user: ZFS root): supports kernel 7.3, so `linux` gets modules too (zfs-kmod; zfs-kmod-lts as before). The userspace is built once, with
the long-term kernel's modules; the modules for `linux` are built from a copy of the tree (--with-config=kernel). The checksum is the release's.
zfs-initramfs (2026-12-07): the dkinitramfs hook for a root on ZFS (files/initramfs-*); installed by choice (the installer).
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).

- r2: the zfs-initramfs subpackage.
- r9 (2026-12-26, the user: dkinitramfs in dksh): the dkinitramfs hook is dksh (dkinitramfs r10 sources NAME.dksh hooks into its dksh /init and registers what they do; an sh hook there runs in its own process and could no longer take over finding and mounting the root (claimRoot)), so the zfs-initramfs subpackage depends on dkinitramfs>=1-r10: the older /init sourced every hook with dash, which would stop at the first line of dksh.
- 2026-12-31 (the user: "too many vulnerabilities to hold the kernel back ... a linux-zfs that builds a kernel compatible
  [with ZFS] and then make the zfs package depend on it"): `linux` moves on to 7.4, which no OpenZFS release supports
  yet (2.4.5 and 2.3.10: Linux-Maximum 7.3). zfs-kmod is now built against linux-zfs (builddeps linux-zfs-devel, the
  /usr/src/linux-7.* tree setup finds), pinned to it (linux-zfs=@built) and installed with zfs and linux-zfs; `zfs`
  depends on linux-zfs, so a system with ZFS has a kernel its modules are for. zfs-kmod-lts is unchanged. dktest found
  the need: on the mail server image zfs-kmod pinned linux=7.3.9-r2 while repo/ had 7.3.9-r3, and apk left the modules
  out. Not built.
