# File systems and encryption

ext4 is the default and the simplest choice. The installer shows the others and greys out any that the live disc or the chosen boot loader cannot support.

| Root file system | `/boot` with dklilo | Pick it for |
|---|---|---|
| ext4 | on the root | everything ordinary |
| ext3, ext2 | on the root | old tools or very small disks |
| btrfs | on the root | snapshots, subvolumes, checksums |
| XFS | a separate ext4 partition | large files and parallel writes |
| ZFS | a separate ext4 partition | datasets, checksums, mirrored and RAID-Z pools |

The installer makes the separate `/boot` (2 GiB) itself on a whole disk or in unused space. With existing partitions you choose it.

## btrfs

With "System snapshots" selected the installer makes the subvolumes `@`, `@home`, `@snapshots`, `@cache` and `@log`, so that the system can be rolled back
without losing your files. Nothing takes snapshots by itself: `snapper` is packaged (`apk add snapper`, timeline and cleanup for btrfs) but the installer does not configure it and its service is not enabled.

```sh
btrfs filesystem usage /
btrfs subvolume snapshot -r / /.snapshots/before-upgrade
btrfs scrub start /           # check every checksum
```

## XFS

XFS can grow (`xfs_growfs /`) but cannot shrink. GRUB cannot read the newest XFS features, so the installer turns them off when GRUB is chosen. Repair is
`xfs_repair`, with the file system unmounted.

## ZFS

Needs the `zfs` and `zfs-initramfs` packages; every ISO carries them. The installer creates the pool `rpool` with the root dataset
`rpool/ROOT/fenriros` and `/home` on its own dataset.

```sh
zpool status
zfs list
zfs snapshot rpool/ROOT/fenriros@before-upgrade
zpool scrub rpool
```

ZFS is built for an exact kernel: the modules package (`zfs-kmod` for `linux`, `zfs-kmod-lts` for `linux-lts`) depends on the kernel's version **and release** (for example `linux=7.3.8-r2`), and the repository ships the two together.
Two consequences, with `zfs` installed:

- While ZFS does not support a new kernel version yet, there are no modules for it, and `apk` keeps the older kernel (it will not upgrade `linux` to a version `zfs-kmod` does not match).
- A rebuild of the *same* kernel version (7.3.8-r2 to -r3) needs the modules rebuilt too; until the matching `zfs-kmod` is in the repository, `apk upgrade` holds the kernel back. If a machine that uses ZFS for its root has the new modules missing, it cannot import its pool at boot. Upgrade the two together (`apk upgrade linux zfs-kmod`), and check `apk list -I 'zfs*'` and `uname -r` before rebooting.
- A kernel you built yourself has no modules from us (kernels.md).

## Encryption (LUKS)

The installer can encrypt the root when it installs to a whole disk with dklilo. You type the passphrase at every boot, with the keyboard layout you chose.
`/boot` stays unencrypted.

```sh
cryptsetup luksChangeKey /dev/sda3       # change the passphrase
cryptsetup luksHeaderBackup /dev/sda3 --header-backup-file header.img    # keep it somewhere else
```

**A forgotten passphrase cannot be recovered.** How the system finds and opens these roots at boot: initramfs.md.

## Other drives

The installer's "other drives" screen can keep and mount a drive with data, format a blank one, or mount NTFS partitions. Later, add lines to `/etc/fstab`
(`blkid` shows the UUIDs); `nofail` lets the system boot when a removable drive is missing.
