# The initramfs of an installed system

An initramfs is a small system the kernel starts first. Its job here is to find the root file system and hand over to the installed system's init. Without one, the kernel mounts the
root itself, which only works for `root=/dev/...` and `root=PARTUUID=...` on a file system and drivers built into the kernel. With one: `root=UUID=` and `root=LABEL=`, roots that need a
module (f2fs), encrypted (LUKS), ZFS, software RAID, LVM and multi-disk btrfs roots. It also gives a shell with the reason on the console when the root cannot be mounted, instead of a kernel panic.

## What is there (milestone 1, 2026-12-02)

- `dkinitramfs` (package `dkinitramfs`) writes `/boot/initrd.img-<suffix>`, where the suffix is the name of the kernel image after `vmlinuz-` (`7.3-FenrirOS` for `/boot/vmlinuz-7.3-FenrirOS`), because dklilo
  pairs `vmlinuz-X` with `initrd.img-X`. Contents (see "How it is put together"): the shell and programs, the kernel's storage, USB, block, RAID, device-mapper and crypto modules and the file systems that are modules, with what they need, and the
  init script. About 11 MB compressed, 23 MB with the splash, encryption and ZFS packages. The same inputs give the same file. `dkinitramfs --help`.
- `kernel-keep` runs it after a kernel is installed or upgraded (`ADD_INITRAMFS=no` in `/etc/kernel-keep.conf` stops that), keeps the initramfs of each retained kernel (`initrd.img-<release>`), and links
  `initrd.img-<suffix>.old` to the previous kernel's.
- `dklilo config` and `dklilo config --add-missing` find `initrd.img-<suffix>` themselves and add the `initrd =` line.

## How it is put together

`dkinitramfs` copies the installed system's own programs into the image, each with the libraries it needs:

- **To boot:** `dash` (as `sh`), `mount`, `umount`, `switch_root`, `setsid`, `blkid`, `mountpoint` (util-linux), `modprobe` (kmod), and `cat`, `sleep`, `mkdir`, `dd`, `stat`, `tr`, `grep`, `sed`. A missing one stops the build of the image.
- **For the recovery shell:** the names in `/usr/lib/dkinitramfs/programs`: the editor `edit`, `bash`, `less`, `find`, `awk`, the usual file commands, `tar` and the compressors, `lsblk`, `findmnt`, `fdisk`, `sfdisk`, `wipefs`, the `fsck` tools, `btrfs`, `mdadm`, `lvm`, `dmesg`, `ps` and more. One the system does not have is left out.
- **Your own:** put names, one per line, in a file under `/etc/dkinitramfs/programs.d/`, then run `dkinitramfs`.
- `reboot`, `poweroff` and `halt` ask the kernel directly (`/proc/sysrq-trigger`), because the system's own talk to dinit. There is no busybox in the image.
- The kernel modules with an index made by `depmod`, the `init` script, the hooks, and the keyboard layout of the `keymap` service (loaded with `loadkeys`).

The image is a compressed cpio archive; `zstd -dc /boot/initrd.img-... | cpio -idm` in an empty directory unpacks it, and `dkinitramfs --list` prints what a new one would hold.

## The kernel command line

`root=` takes `/dev/NAME`, `UUID=`, `LABEL=`, `PARTUUID=` (GPT, or MSDOS `ID-NN`) and `PARTLABEL=`; `rootfstype=`, `rootflags=`, `ro` (the default) or `rw`, `init=`, `rootwait` (wait for the device as long
as it takes: USB drives), `rootdelay=N` (seconds to wait without `rootwait`; the default is 10). For trouble: `rd.shell` (a shell before anything is mounted), `rd.break=premount|mount|pre-switch` (a shell at that
stage), `rd.debug` (every command is printed). A shell that follows a failure returns to the search when you type `exit`.

Other words `init` reads: `quiet` (fewer messages). From the packages below: `rd.luks.uuid=`, `rd.luks.name=`, `rd.luks.options=discard`, `zfs.force`, `splash`, `nosplash`, `selinux=0`, `enforcing=0|1`.

The kernel hands PID 1 the words it does not recognise: those without `=`, and everything after `--`, as arguments; `KEY=value` words go into the environment. `init` passes them on to the real init (since `dkinitramfs` r8 and `live-initramfs` r11). dinit understands `single` (the service of that name starts instead of `boot`), `--quiet`, `--console-level LEVEL` and `-t SERVICE`; it ignores other plain words such as `auto` or `splash`. Example: `root=... single`, or `root=... -- --quiet`. Before those releases the arguments were dropped. Covered by the `args` case of `tests/initramfs.sh` (written 2026-12-09, **not yet run**).

To boot by hand: in the shell, mount your root on `/newroot` and type `exit`. `init` does the hand-over itself and gives the new init `/dev/console`. Do not run `switch_root` yourself. The live ISO's recovery shell works the same way.

## Which drivers go in

By default every storage, USB, RAID, device-mapper and crypto driver, so the image boots wherever the disk is moved. For a smaller image with only what this machine is using
(loaded modules, the devices in `/sys`, the file systems mounted or in `fstab`, plus keyboard, USB controller and crypto drivers):

    dkinitramfs --modules host            # once
    echo MODULES=host >> /etc/dkinitramfs/config     # every time, kernel upgrades included

Such an image may not boot after the disk moves to other hardware, or from a controller that was not in use when it was made. The previous kernel's image is not remade by an upgrade, so it
stays as a fallback; after changing hardware, use `--modules all` first.

## Software RAID, LVM and btrfs roots

The hooks come with the tools: installing `mdadm`, `lvm2` or `btrfs-progs` next to `dkinitramfs` also installs `mdadm-initramfs`, `lvm2-initramfs` or `btrfs-progs-initramfs`. Run
`dkinitramfs` afterwards. `/boot` must be a plain partition (ext4, FAT, or btrfs): dklilo reads neither RAID nor LVM.

- **RAID:** every array found is assembled; `ARRAY` lines in `/etc/mdadm.conf` keep their names. Use `root=UUID=` or `root=LABEL=`. With a disk missing, the root's array is started degraded
  after 8 seconds (`rd.md.degraded=N`); `rd.md=0` leaves arrays alone. A degraded array that does not hold the root is not started: nothing waits for it.
- **LVM:** all volume groups are activated, so `root=/dev/VG/LV`, `/dev/mapper/VG-LV`, `UUID=` and `LABEL=` work, and so do other volumes in `fstab`. `rd.lvm=0` turns it off. LVM on RAID and
  LVM on LUKS work in that order; LUKS inside a logical volume is not handled.
- **btrfs:** a subvolume root needs only `rootflags=subvol=NAME`. A file system over several disks needs the hook.

## Encrypted root (LUKS)

Package `cryptsetup-initramfs`. On the kernel command line: `rd.luks.uuid=UUID` (opens `/dev/mapper/luks-UUID`) or `rd.luks.name=UUID=NAME`, and `rd.luks.options=discard` for SSD trim; then
`root=/dev/mapper/...`. The passphrase is asked on the splash screen if there is one, otherwise on the console, with the installed system's keyboard layout. `/boot` must be an unencrypted partition.

## ZFS root

Packages `zfs` and `zfs-initramfs`; the modules (`zfs-kmod` for `linux`, `zfs-kmod-lts` for `linux-lts`) come with them. `root=ZFS=pool/dataset` or `root=zfs:pool/dataset`; `zfs.force` imports a pool
another host used last. A natively encrypted dataset asks for its passphrase. `/boot` must be a separate partition, because dklilo cannot read ZFS. `/etc/hostid` goes into the image, so make it
(`zgenhostid`) before generating. Enable the `zfs` service for the other datasets.

The ZFS modules are built for one exact kernel. When ZFS does not yet support a new kernel, a system with `zfs` installed keeps the older kernel until it does. If you do not use ZFS, remove
`zfs` and `zfs-initramfs`.

## The splash screen

Package `plymouth`, with upstream's `spinner` theme. `splash` on the kernel command line starts it; `nosplash` or no `splash` gives the boot messages. Esc shows them during a splash boot. Another theme:
`plymouth-set-default-theme NAME`, then run `dkinitramfs` again. On a screen the firmware left at 800x600 or 1024x768, plymouth uses text instead of graphics. The live ISOs have no splash yet.

## Stopping at a text login

`fenriros.text` on the kernel command line boots to the text consoles without starting the login screen (greetd or sddm). Nothing on disk changes; `dinitctl start greetd` (or `sddm`) starts it. The ISOs
have a boot entry ending in `-text` for this. On an installed system, add a boot entry with `nosplash fenriros.text` and without `quiet`.

After installing or removing any of these packages, run `dkinitramfs` again (as root) before rebooting.

## Checked

- 2026-12-02, QEMU with the 7.3.6 kernel of `dkde-devel-cli-20261202-0812` (`tests/initramfs.sh`): root by device name, UUID and LABEL on virtio; UUID on NVMe; LABEL on SATA (AHCI); UUID on a USB stick with `rootwait`;
  PARTUUID on a GPT partition (an asymmetric GUID, so a byte-order error fails); `rw`; `rootfstype=`; the messages and the shell when the root is missing, `root=` is absent, the root has no `/sbin/init`; `rd.break=mount`.
- `kernel-keep` with a fake generator (`tests/kernel-keep.sh`, 14 checks): written for the newest kernel, kept and linked for the retained one, pruned with its kernel, a failing generator does not stop an upgrade.
- 2026-12-07, QEMU: a LUKS root (right and wrong passphrase, a German keyboard layout; `tests/initramfs-luks.py`); the splash screen's passphrase prompt; a ZFS root, plain and encrypted, with a minimal root file system.
- 2026-12-08, QEMU, installed from `dkde-devel-20261208-0549` through dklilo (BIOS): a full system on ZFS (permissive, enforcing, a desktop login under enforcing); an encrypted ext4 root from an answers file with only a public key, unlocked at the prompt; the text-login entry on ext4 and ZFS.
- 2026-12-08, QEMU, the version without busybox (generator, init and hooks from the tree): `tests/initramfs.sh`, `tests/initramfs-luks.py`; `tests/initramfs-storage.sh`: RAID 1 (also with a disk missing), LVM over two disks, LVM on RAID, a btrfs subvolume over two disks, and a `--modules host` image.
- Not checked: a real machine; UEFI with an encrypted or ZFS root; an encrypted ZFS root, or an encrypted system under enforcing, when installed; the graphical splash on an installed system; f2fs roots; RAID, LVM or btrfs roots installed by hand or by the installer.

## SELinux

When the installed system has a policy (`/etc/selinux/config`, `selinux-policy-targeted`), the post-mount hook `50-selinux` loads it before the hand-over, so init runs in its own domain and not the kernel's. Regenerate the initramfs after installing or updating the policy. `selinux=0` skips it; `enforcing=0|1` overrides the mode. If the hook does nothing, the `selinux` dinit service loads the policy later. See `selinux.md`.
