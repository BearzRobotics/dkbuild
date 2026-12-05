# The initramfs of an installed system

An initramfs is a small system the kernel starts first. Its job here is to find the root file system and hand over to the installed system's init. Without one, the kernel mounts the
root itself, which only works for `root=/dev/...` and `root=PARTUUID=...` on a file system and drivers built into the kernel. With one: `root=UUID=` and `root=LABEL=`, roots that need a
module (f2fs), and, as hooks are added, LUKS, LVM and RAID. It also gives a shell with the reason on the console when the root cannot be mounted, instead of a kernel panic.

## What is there (milestone 1, 2026-12-02)

- `dkinitramfs` (package `dkinitramfs`) writes `/boot/initrd.img-<suffix>`, where the suffix is the name of the kernel image after `vmlinuz-` (`7.3-FenrirOS` for `/boot/vmlinuz-7.3-FenrirOS`), because dklilo
  pairs `vmlinuz-X` with `initrd.img-X`. Contents: a static busybox, the kernel's storage, USB, block, RAID, device-mapper and crypto modules and the file systems that are modules, with what they need, and the
  init script. About 3 MB compressed. The same inputs give the same file. `dkinitramfs --help`.
- `kernel-keep` runs it after a kernel is installed or upgraded (`ADD_INITRAMFS=no` in `/etc/kernel-keep.conf` stops that), keeps the initramfs of each retained kernel (`initrd.img-<release>`), and links
  `initrd.img-<suffix>.old` to the previous kernel's.
- `dklilo config` and `dklilo config --add-missing` find `initrd.img-<suffix>` themselves and add the `initrd =` line.

## The kernel command line

`root=` takes `/dev/NAME`, `UUID=`, `LABEL=`, `PARTUUID=` (GPT, or MSDOS `ID-NN`) and `PARTLABEL=`; `rootfstype=`, `rootflags=`, `ro` (the default) or `rw`, `init=`, `rootwait` (wait for the device as long
as it takes: USB drives), `rootdelay=N` (seconds to wait without `rootwait`; the default is 10). For trouble: `rd.shell` (a shell before anything is mounted), `rd.break=premount|mount|pre-switch` (a shell at that
stage), `rd.debug` (every command is printed). A shell that follows a failure returns to the search when you type `exit`.

## Checked

- 2026-12-02, QEMU with the 7.3.6 kernel of `dkde-devel-cli-20261202-0812` (`tests/initramfs.sh`): root by device name, UUID and LABEL on virtio; UUID on NVMe; LABEL on SATA (AHCI); UUID on a USB stick with `rootwait`;
  PARTUUID on a GPT partition (an asymmetric GUID, so a byte-order error fails); `rw`; `rootfstype=`; the messages and the shell when the root is missing, `root=` is absent, the root has no `/sbin/init`; `rd.break=mount`.
- `kernel-keep` with a fake generator (`tests/kernel-keep.sh`, 14 checks): written for the newest kernel, kept and linked for the retained one, pruned with its kernel, a failing generator does not stop an upgrade.
- Not checked: a real machine; an f2fs, LUKS, LVM or RAID root; the image build calling it; an ISO that contains it.

## SELinux

When the installed system has a policy (`/etc/selinux/config`, `selinux-policy-targeted`), the post-mount hook `50-selinux` loads it before the hand-over, so init runs in its own domain and not the kernel's. Regenerate the initramfs after installing or updating the policy. `selinux=0` skips it; `enforcing=0|1` overrides the mode. If the hook does nothing, the `selinux` dinit service loads the policy later. See `selinux.md`.
