# The initramfs for installed systems

Status: **milestone 1 written and tested (2026-12-02), not yet in an ISO.** `dkinitramfs` (package `dkinitramfs`; generic mode only) writes `/boot/initrd.img-<kernel image suffix>`;
`kernel-keep` calls it after a kernel is installed and keeps the retained kernels' initramfs files; `tests/initramfs.sh` boots it in QEMU (root by device name, UUID, LABEL, PARTUUID on virtio, NVMe,
SATA and USB; the messages when the root is missing or has no init). LUKS root works since 2026-12-07 (package `cryptsetup-initramfs`: `rd.luks.uuid=`, `rd.luks.name=UUID=NAME`,
`rd.luks.options=discard`; the installed keyboard layout is in the image; `tests/initramfs-luks.py`; not yet through a boot loader or in the installer).
ZFS root (package `zfs-initramfs`) and the plymouth splash were added the same day; see `docs/os/initramfs.md` for how they are used and what was tested.
Since r7 (2026-12-08) the image is not a busybox system: dash, util-linux, kmod and coreutils programs with their libraries, and `files/programs` for the recovery shell; busybox is only a command of its own.
Since r10 (2026-12-26, the user: written in dksh) the generator and `/init` are dksh scripts (dksh 0.16.0-alpha.9 or newer, which goes into the image; dash stays for the recovery shell and for hooks in sh). See "Hooks" below for what changed for them. The live ISO's initramfs (`live-initramfs`) is still busybox.
Not done: host-only mode, LVM, RAID, f2fs and multi-device btrfs checks, resume, fsck. dklilo loads
`/boot/microcode.img` as a separate `initrd =` line, so early microcode needs nothing in the image. Below: the design as written 2026-11-20.

Design status of 2026-11-20: design, not implemented. btrfs and XFS are built into the kernel from linux r4 / linux-lts r4 (decided 2026-11-20; both kernels have since been built; booting from a btrfs or XFS root is not tested), so a single-disk btrfs or XFS root already boots without it; the initramfs is for what has to be assembled first. The live ISOs already have an
initramfs (`live-initramfs`); installed systems have none, and boot because the
kernel has ext4, NVMe, SATA (AHCI), USB storage and virtio built in.

## Why

The kernel's file system and storage drivers are a mix of built in (`=y`) and
modules (`=m`). In the current config (`packages/l/linux/files/config`):

| Built in | Modules |
|---|---|
| ext4, btrfs, XFS, vfat, exFAT, NTFS3, ISO 9660, squashfs, overlayfs, UDF | **f2fs** |
| device-mapper core, MD core | **dm-crypt**, dm-thin, **MD RAID0/1/10/4/5/6** |
| NVMe, AHCI, USB storage, virtio-blk, loop | |
| AES, XTS, zstd initramfs decompression, CPU microcode support | the kernel crypto user API |

A root file system on a module cannot be mounted by the kernel before init runs,
so f2fs, LUKS, LVM and RAID roots need an initramfs that loads the
module, assembles the devices and mounts the root. The kernel also cannot turn
`root=UUID=...` or `root=LABEL=...` into a device without help (only
`root=/dev/...` and `root=PARTUUID=...` work), which an initramfs fixes too.
Until then, boot loader settings must give `root=PARTUUID=`: `gen-systemd-boot`
and GRUB's defaults use `root=UUID=` (the overrides are in `docs/install.md`, 6b
and 6c; `dkinstaller` writes them itself).

## Two ways, and we want both

1. **Built in** (done in linux r4 and linux-lts r4: `CONFIG_BTRFS_FS=y`, `CONFIG_XFS_FS=y`, with XFS quota and POSIX ACL;
   a few hundred kilobytes each). A single-disk btrfs or XFS root then boots with no
   initramfs, like ext4 does today. Cheap, and the simple case stays simple.
   It cost a kernel rebuild, which has been done.
2. **An initramfs for installed systems**, for everything that has to be
   assembled first (LUKS, LVM, RAID, multi-device btrfs), for `root=UUID=` and
   `root=LABEL=`, and so for dklilo's `root=PARTUUID=` too.

## Design

- **Generated on the target, at kernel install.** A kernel hook
  (`/usr/lib/kernel.d/NN-initramfs.sh`, the mechanism `99-grub.sh` already uses)
  runs a generator (`dkinitramfs`, a POSIX shell script on BusyBox) that writes
  `/boot/initrd.img-<version>`. That name is already what `gen-systemd-boot`
  looks for (it adds an `initrd` line when the file exists) and what GRUB's
  `grub-mkconfig` finds. dklilo needs an `initrd =` line in its config.
- **What goes in:** a static BusyBox, the modules the system needs and their
  dependencies (`modules.dep`), and helper programs; since 2026-12-07 a hook may bring dynamically linked ones, with their libraries. Compressed with zstd (the kernel already has `RD_ZSTD`).
- **Two modes:** *host-only* (default: reads `/etc/fstab`, `/etc/crypttab` and the
  devices under `/`, and includes only the modules those need; small) and
  *generic* (every storage and file system module; for moving the disk to
  another machine, and for the rescue image).
- **Deterministic output:** files added in sorted order, timestamps set from
  `SOURCE_DATE_EPOCH`, so the same inputs give the same image.
- **Kernel command line:** `root=` (`/dev/...`, `UUID=`, `LABEL=`, `PARTUUID=`),
  `rootfstype=`, `rootflags=` (`subvol=@` for btrfs), `ro`/`rw`, `init=`,
  `resume=`, `rd.break=<stage>`, `rd.shell`, `rd.luks.uuid=` / `rd.luks.name=`,
  `rd.lvm`, `rd.md`. Everything the kernel does not take itself (`single`, the words after `--`) is handed to the
  installed system's init as arguments, `KEY=value` words in its environment.
- **Modules that must not load** (dkinitramfs r9, 2026-12-26): `modprobe.blacklist=MOD,MOD` (also `MOD:MOD`) keeps them out of
  the initramfs (init loads the storage drivers with `modprobe -b`) and of the installed system: the names are written to
  `/run/modprobe.d/kernel-cmdline-blacklist.conf`, and that `/run` is the installed system's (early-filesystems mounts it only
  when it is not there). `module_blacklist=MOD,MOD` is the kernel's own word: it refuses to load them at all. The system's
  `/usr/lib/modprobe.d` and `/etc/modprobe.d` are copied into the image, so a blacklist there applies before the root is mounted too.
- **Hooks:** `pre-mount` and `post-mount` directories in the image, so a feature
  is a small script plus the tools it needs, and a missing tool is a build error
  of the image, not a boot failure. Since r10 (2026-12-26) a hook named `NAME.dksh` is sourced once by the dksh `/init`, in its
  global scope, and registers functions that init calls on every try: `onPreMount(f)`, `onPostMount(f)`, `onWaitRoot(f)` (called
  with the seconds waited while the root is missing or will not mount: mdadm, lvm, btrfs) and `claimRoot(find, mount)` (zfs: the
  hook finds and mounts the root itself). It reads `root`, `rootDev`, `rootFsType`, `rootFlags`, `rwMode`, `quiet` and `cmdline`,
  and calls `say`, `info`, `emergency`, `loadDevices`, `isBlockDevice`, `isCharDevice` and `isExecutable`; its own top-level names start with its
  name, as all hooks share one scope. Any other hook is sh and runs in its own process on every try, with `$root`, `$dev`, `$rwmode`,
  `$rootfstype`, `$rootflags` and `$quiet` set and `say`, `info` and `load_devices` defined (dkfreeze's hook is one). A hook that fails
  is reported and the boot goes on. `build.d` hooks run in the generator: `NAME.dksh` is sourced and calls `addFile(PATH, AS)`,
  `addBinary`, `addProgram`, `say`, `die` with `ROOT` and `R`; an sh one gets `add_file`, `add_binary`, `say`, `die`, `$ROOT` and `$R`.
  The hooks of btrfs-progs, cryptsetup, lvm2, mdadm, plymouth (now in `plymouth-initramfs`) and zfs are dksh and depend on
  `dkinitramfs>=1-r10`: the dash `/init` before it sourced every hook and would stop at a dksh one.
- **SELinux** (`hooks/post-mount.d/50-selinux`, from r3, 2026-12-05): after the root is mounted, the policy in the installed system's
  `/etc/selinux/<SELINUXTYPE>/policy/policy.NN` (the newest the kernel reads) is written to `/sys/fs/selinux/load` in one write, and
  `enforce` is set from `enforcing=0|1` on the command line, else from `SELINUX=` in `/etc/selinux/config`. Init then runs in its own
  domain. Skipped when `selinux=0`, no SELinux in the kernel, no config or policy, or `SELINUX=disabled`; a failure is said and the boot
  goes on (the `selinux` dinit service then falls back to `load_policy -i`). Needs the kernel's selinuxfs and the policy store made.
- **When it fails:** drop to a shell (dash on the console; BusyBox until r7) with the
  reason printed, never a silent hang. The dksh `/init` catches its own errors and a hook's, and gives the shell then too: when
  `/init` ends, the kernel panics.

## What to expand it with, in priority order

1. **btrfs, XFS and f2fs roots**, with `root=UUID=` / `LABEL=`, btrfs
   `rootflags=subvol=@`, and `btrfs device scan` for multi-device btrfs. Needs the
   modules and `btrfs` (from btrfs-progs) built static.
2. **LUKS (dm-crypt) root.** The most asked for after btrfs. Needs
   `cryptsetup` static (with its argon2 and the AES/XTS already in the kernel),
   a passphrase prompt on the console (so the console keymap must be in the
   image), and `/etc/crypttab`. Note dklilo cannot read an encrypted `/boot`, so
   `/boot` stays unencrypted, or use GRUB.
3. **Early CPU microcode.** An uncompressed cpio with the Intel or AMD microcode
   prepended to the initramfs (the kernel has `CONFIG_MICROCODE=y`); the
   microcode comes from the firmware packages.
4. **Resume from hibernation:** `resume=` and, for a swap *file* (btrfs), the
   offset.
5. **LVM (including thin) and mdadm RAID roots.**
6. **fsck before mounting** the root (`e2fsck` for ext4), and the emergency shell
   and `rd.*` debug options above.
7. **Later:** ZFS root (ZFS is prebuilt per kernel flavor in the tree), unlocking
   LUKS with a TPM 2.0 or FIDO2 key, network roots (NFS, iSCSI), and unified
   kernel images (kernel + initramfs + command line in one signed file, which
   systemd-boot boots directly and helps Secure Boot).

## ZFS root

Implemented 2026-12-07 (`packages/z/zfs/files/initramfs-*`): the hook (since 2026-12-26 through `claimRoot`) replaces init's `resolve_root` and `mount_root` for `root=ZFS=` and `root=zfs:`, imports with `zpool import -N` (no zpool.cache),
loads the key of an encrypted dataset, and mounts with `mount.zfs`. `modules.d/zfs` names the modules (`spl`, `zfs`); the generator copies the programs with their libraries. ZFS 2.4.5 builds modules for
`linux` (7.3) and `linux-lts`. Open: a `zfs` package upgrade does not regenerate the initramfs by itself; dklilo cannot read ZFS, so `/boot` is a separate partition.

## Also needed outside the initramfs

- **The installer** (`dkinstaller`) only made an ext4 root: since 0.0.6 it
  offers ext2/3/4, btrfs and XFS (XFS only with GRUB or systemd-boot) and shows
  each one's missing tools or reason (dkinstaller SPEC 5.3.4); ZFS root support in the installer is being written for 0.0.9-rc.11. Still to do there: a btrfs subvolume layout (`@`, `@home`) with
  `rootflags=subvol=@` in the loader config.
- **dklilo** reads btrfs but not XFS: with an XFS root, `/boot` must be a
  separate ext4 or FAT partition (or use GRUB).
- **The default `/etc/default/grub`** said `GRUB_DISTRIBUTOR="Chimera"` and
  `quiet splash` (copied from Chimera's package); it now says FenrirOS and no
  splash.
- **The live initramfs** stays separate (it only uses the kernel's built-in
  drivers and mounts a squashfs under a RAM overlay); the installed one shares
  BusyBox and the generator's helper scripts with it where that is simple.
