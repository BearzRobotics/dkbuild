# dkinitramfs

dkinitramfs: writes the initramfs of an installed system (docs/initramfs.md): a static busybox, the storage, USB, RAID, device-mapper and crypto modules with what they need,
an init script that finds the root by /dev name, UUID, LABEL or PARTUUID (rootwait), mounts it and hands over, and a shell with the reason when it cannot. Hooks (pre-mount.d,
post-mount.d) are how LUKS, LVM and RAID are added later. Added 2026-12-02 (the user: "put that right before the ISOs"). Milestone 1: generic mode only. Tested by tests/initramfs.sh.
r3 (2026-12-05): hooks/post-mount.d/50-selinux loads the installed system's SELinux policy before the hand-over (busybox only: policy.NN written to selinuxfs in one write, enforce
from enforcing= or /etc/selinux/config), so init runs in its own domain; skipped without SELinux, a policy or with SELINUX=disabled / selinux=0. The dinit `selinux` service skips its load then.
r4 (2026-12-07): the installed keyboard layout goes into the image (for a passphrase prompt; the LUKS hook is cryptsetup-initramfs).
r5 (2026-12-07): hooks may bring dynamic programs (their libraries are copied) and build.d scripts for files; for plymouth, and later ZFS.
r6: modules.d (packages name further modules, for ZFS); the Hyper-V drivers load only under Hyper-V.
r8 (2026-12-09, the user's question): /init hands the kernel's leftover command-line arguments to the real init (`single`, `--quiet`, everything after `--`); it dropped them before.
r7 (2026-12-08, the user): no longer a busybox system. dash is the shell; mount, switch_root, blkid, setsid and modprobe are the real ones; the keyboard
layout is loaded with loadkeys; programs for the recovery shell (files/programs, with the editor `edit`) and the system's additions in
/etc/dkinitramfs/programs.d. busybox stays only as a command of its own. The new init gets /dev/console (a user's machine needed it).
r9 (2026-12-26, the user: blacklist modules from the kernel command line, as the old SystemRescue disk could): modprobe.blacklist=
(commas, or colons) is honoured in the initramfs (init loads the storage drivers with modprobe -b) and is written to
/run/modprobe.d for the installed system; the system's modprobe.d files go into the image. A program both the program list and a
hook's #needs ask for (lvm) is no longer copied twice, which failed for a user who is not root (dkinitramfs --list).
r10 (2026-12-26, the user: written in dksh): the generator and /init are dksh scripts (0.16.0-alpha.9 or newer; the generator
refuses a system whose dksh is older, which /init could not run). dash stays for the recovery shell and for hooks in sh.
Hooks named NAME.dksh are sourced once by /init and register functions (onPreMount, onPostMount, onWaitRoot, claimRoot); any
other hook is sh and runs in its own process with $root, $dev, $rwmode and $rootflags in its environment (dkfreeze's is one).
The hooks of btrfs-progs, cryptsetup, lvm2, mdadm, plymouth and zfs moved to dksh at the same time and need this release. The
image carries /dev/console as a second, hand-written cpio archive, so the kernel gives /init the console from its first line.
A manual page, dkinitramfs(8), with the kernel command line and how to blacklist modules (the user's uncle's request).

- r11 (2027-01-01): a module a modules.d file names that this kernel lacks is a warning, not the end of the run. zfs names
  spl and zfs, which only linux-zfs has; with both kernels installed (the ZFS images, or `apk add zfs` on a system with
  linux), linux's initramfs failed ("no module spl for 7.3.9-FenrirOS (zfs asks for it)"), so every linux upgrade would
  have left it without one. Found by `dkbuild image --test` on the mail server image (dktest: "dkinitramfs lists an
  image for the running kernel"). Tried on a mock root with the host's kernel: the warnings, then the rest of the run.
  Not built.
