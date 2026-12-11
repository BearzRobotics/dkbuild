# Recovery

What to do when the system does not boot, you have lost a password, or an upgrade left something broken. Work down the list: each step needs less of the
installed system than the one before.

## The other boot entries

The boot menu has more than the default entry. Pick one with the arrow keys:

| Entry | What it changes | Use it when |
|---|---|---|
| `FenrirOS (safe mode)` | `nomodeset`: no kernel graphics driver | the screen goes black or garbled during boot |
| `FenrirOS (SELinux permissive)` | `enforcing=0`: SELinux logs instead of blocking | logins or services fail, and `dmesg` shows `avc: denied` |
| `FenrirOS (text login)` | no graphical login | the desktop or login screen is what fails |

## Editing the kernel command line

In the dklilo menu press `e` on an entry. Add words at the end of the line and press Enter. The change lasts for that one boot. (GRUB: also `e`, then
Ctrl+X. systemd-boot: `e`, then Enter.)

| Add | You get |
|---|---|
| `single` | dinit starts only the single-user service, for repairs with the system mostly up |
| `init=/bin/bash` | a bash shell instead of init: nothing else is started |
| `init=/bin/sh` | the same with dash, the smallest shell |
| `init=/usr/bin/dksh` | the same with dksh |
| `rd.shell` | a shell in the initramfs, before the root file system is mounted |
| `rd.break=mount` | an initramfs shell just after the root is mounted |

If SELinux is enforcing, add `enforcing=0` too.

## A shell as init

With `init=/bin/bash` (or `sh`, or `dksh`) you are root with no password asked. The root file system is read-only and nothing is running.

```sh
mount -o remount,rw /
mount -t proc proc /proc      # if /proc is empty
mount -a                      # the other file systems in fstab
```

Common repairs:

```sh
passwd root                   # a forgotten root password
passwd alice                  # or a user's
usermod -U alice              # unlock an account
msedit /etc/fstab             # a wrong line in fstab
dklilo check /boot/dklilo.conf
dkinitramfs                   # rebuild the initramfs
```

After changing passwords on a system with SELinux: `restorecon /etc/passwd /etc/shadow`.

There is no init to talk to, so `reboot` does not work. Either carry on with a normal boot:

```sh
exec /sbin/init
```

or restart the machine:

```sh
sync
mount -o remount,ro /
echo b > /proc/sysrq-trigger
```

**Anyone who can use the boot menu can do this.** A dklilo `password` with `restricted` entries stops casual editing (boot-loader.md). Only disk
encryption (filesystems.md) protects the files from someone holding the machine.

## Programs that work when libraries are broken

A damaged C library or dynamic loader stops ordinary programs from starting. These are statically linked, so they still run:

| Job | Programs |
|---|---|
| Shells | `sh` (dash), `bash`, `dksh` |
| Files | `cp`, `mv`, `rm`, `ln`, `ls`, `cat`, `dd`, `chmod`, `chroot` and almost all of coreutils; `find`, `xargs`, `grep`, `sed`, `tar` |
| Disks | `mount`, `umount`, `blkid`, `lsblk`, `findmnt`, `fdisk`, `sfdisk`, `wipefs`, `blockdev`, `losetup`, `swapon`, `swapoff`, `fsck`, `e2fsck`, `fsck.fat`, `mkfs.fat` |
| System | `dinit`, `dinitctl`, `shutdown`, `sulogin`, `dmesg` |
| Help | `man` (dkman) |

`apk`, `passwd`, `mkfs.ext4` and the editors are **not** static. If those fail, use the live ISO (below). `apk add busybox` installs a static BusyBox with
its own `vi` and many other tools: run them as `busybox vi FILE`. Install it before you need it.

## From the live ISO

Boot any FenrirOS ISO (the `rescue` ISO has the most tools), then `sudo -i`.

```sh
lsblk -f                               # find your root partition
mount /dev/sda3 /mnt
mount /dev/sda1 /mnt/boot              # only if you have a separate /boot
mount /dev/sda2 /mnt/boot/efi          # UEFI
mount --bind /dev /mnt/dev
mount -t proc proc /mnt/proc
mount --rbind /sys /mnt/sys && mount --make-rslave /mnt/sys
chroot /mnt /bin/bash
```

For an encrypted root run `cryptsetup open /dev/sda3 root` first and mount `/dev/mapper/root`. For btrfs with subvolumes add `-o subvol=@`. For ZFS:
`zpool import -f -R /mnt rpool && zfs mount rpool/ROOT/fenriros && zfs mount -a`.

Inside the chroot you can repair the system:

```sh
apk fix                        # reinstall files that are damaged or missing (needs a repository: updating.md)
dkinitramfs                    # rebuild the initramfs
exit
dklilo install-uefi --yes /mnt/boot/efi    # reinstall the boot loader (BIOS: dklilo install-bios --yes /dev/sda)
umount -R /mnt
```

## Installing over a broken system

With "use the existing partitions" the installer can keep a root file system instead of formatting it, and copies the system over what is there. Back up
first: it replaces system files.
