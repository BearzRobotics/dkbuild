# Installing FenrirOS by hand

For when `dkinstall` does not work (a bug, a layout it does not offer), or when you want to know and control every step. These are the steps
the installer runs, in the same order, written as commands.

**Status.** Written 2026-12-04 from the installer's own log (dkinstaller 0.0.9, `docs/bug-data/2026-12-04-dkinstaller-rc4-bios-panic/`).
The partition layout, the copy, the users and the dklilo commands are what the installer ran in its tests (its log is in `docs/bug-data/`); the fstab, the sudoers line and the partition table are the installer's own text. Nobody has followed this page
by hand from start to end yet. The GRUB and systemd-boot parts are what the installer does, written out; they are marked.

You need: the live ISO booted (any dkde-devel image), a root shell (`sudo -i`; the live user is `live`, no password), and the disk you will erase.
Everything below uses `/dev/sda` and `/mnt/target` (and the layout of step 1); use your own names. **This erases the disk.** `lsblk` first.

## 1. Partition

The installer uses one layout for BIOS and UEFI alike (GPT): a 1 MiB BIOS boot partition, a 512 MiB EFI System Partition, and the rest as the root.
That way the same disk boots under either firmware.

```sh
wipefs -a /dev/sda
sfdisk --wipe-partitions always /dev/sda <<'EOF'
label: gpt
first-lba: 2048

size=1MiB, type=21686148-6449-6e6f-744e-656564454649
size=512MiB, type=c12a7328-f81f-11d2-ba4b-00a0c93ec93b
type=0fc63daf-8483-4772-8e79-3d69d8477de4
EOF
udevadm settle --timeout=30
lsblk /dev/sda
```

That gives `/dev/sda1` (BIOS boot, no filesystem), `/dev/sda2` (the ESP) and `/dev/sda3` (the root). On an NVMe disk the names are `/dev/nvme0n1p1` and so on.
The wait before `lsblk` matters: formatting right after `sfdisk` can find a partition missing.

## 2. Filesystems and mounting

```sh
mkfs.vfat -F 32 /dev/sda2
mkfs.ext4 -F /dev/sda3
mkdir -p /mnt/target
mount /dev/sda3 /mnt/target
mkdir -p /mnt/target/boot/efi
mount /dev/sda2 /mnt/target/boot/efi
```

Other root filesystems (btrfs, xfs ...) work if the kernel has them and the boot loader can read the kernel from the root. Their `mkfs` tool has to be on the live
system (`ls /usr/sbin/mkfs.*`).

## 3. Copy the system

The installer unpacks the live system's image onto the new root; you do the same:

```sh
unsquashfs -f -d /mnt/target /run/live/medium/live/rootfs.sfs
```

This takes a few minutes. The image is the same one you booted, minus what is in RAM. (An install from the package repository with
`apk --root /mnt/target --initdb add base linux ...` is possible too, but nobody has tried it here, so it is not described.)

## 4. Configure the new system

The values below are examples (the heredoc asks `blkid` for the UUIDs).

```sh
cd /mnt/target
cat > etc/fstab <<EOF
UUID=$(blkid -s UUID -o value /dev/sda3)  /          ext4  defaults    1 1
UUID=$(blkid -s UUID -o value /dev/sda2)  /boot/efi  vfat  umask=0077  0 2

proc      /proc           proc      nosuid,noexec,nodev        0 0
sysfs     /sys            sysfs     nosuid,noexec,nodev        0 0
devpts    /dev/pts        devpts    gid=5,mode=620             0 0
tmpfs     /run            tmpfs     defaults                   0 0
devtmpfs  /dev            devtmpfs  mode=0755,nosuid           0 0
cgroup2   /sys/fs/cgroup  cgroup2   nosuid,noexec,nodev        0 0
EOF
echo myhost > etc/hostname
printf '127.0.0.1\tlocalhost\n127.0.1.1\tmyhost\n' > etc/hosts
ln -sf ../usr/share/zoneinfo/America/Chicago etc/localtime
rm -f etc/machine-id
```

(The installer's exact `hosts` and `fstab` text may differ in spacing. The six system lines are its own.)

The live system has one boot-time service that sets the console keymap; `etc/dinit.d/keymap` and its link in `etc/dinit.d/boot.d/` are written by the installer from
your choice. Skip it, or copy the file from the live system and change the map name inside.

## 5. Users

The live user `live` and the live image's autologin have to go, and you need your own user. Run these in the new system with its devices mounted:

```sh
mount --bind /dev  /mnt/target/dev
mount -t proc proc /mnt/target/proc
mount --rbind /sys /mnt/target/sys && mount --make-rslave /mnt/target/sys

chroot /mnt/target passwd root
for g in wheel video render audio input cdrom plugdev dialout lp kvm; do groupadd -R /mnt/target -r -f $g; done
chroot /mnt/target useradd -m -G wheel,video,render,audio,input,cdrom,plugdev,dialout,lp,kvm -s /bin/bash alice
chroot /mnt/target passwd alice
chroot /mnt/target userdel -r live
sed -i 's| --autologin live | |' /mnt/target/etc/dinit.d/tty1
rm -f /mnt/target/etc/dinit.d/dkinstall-auto /mnt/target/etc/dinit.d/boot.d/dkinstall-auto /mnt/target/usr/lib/dinit.d/dkinstall-auto
echo '%wheel ALL=(ALL:ALL) ALL' > /mnt/target/etc/sudoers.d/00-wheel   # the installer checks it first: visudo -c -f
chmod 440 /mnt/target/etc/sudoers.d/00-wheel
```

(The last block is what the installer's log shows, as plain commands. On a desktop image `greetd` also starts the live session: look at
`/mnt/target/etc/greetd/config.toml` and remove its `[initial_session]` section.)

## 6. The initramfs

```sh
chroot /mnt/target dkinitramfs --name "$(ls /mnt/target/usr/lib/modules | sort -V | tail -n 1)"
```

This writes `/boot/initrd.img-<kernel>`. The system boots without it too when the kernel is told the root by partition id (`root=PARTUUID=...
rootwait`), but with it the root can be a UUID, a label or a device the kernel finds late. See `initramfs.md`.

## 7. The boot loader

Pick one. Whatever you pick, `ls /mnt/target/boot` shows the kernel (`vmlinuz-<version>`), `microcode.img` and the `initrd.img-<version>`.

### dklilo (BIOS or UEFI)

Write `/mnt/target/boot/dklilo.conf` (the partition id is `blkid -s PARTUUID -o value /dev/sda3`; leave out the `initrd` lines for files that do not exist):

```
timeout = 50
default = FenrirOS

image = /boot/vmlinuz-<version>
    label = FenrirOS
    root = PARTUUID=<root partuuid>
    initrd = /boot/microcode.img
    initrd = /boot/initrd.img-<version>
    append = "ro rootwait quiet"
```

Then, from the live system, with the target still mounted:

```sh
dklilo install-bios --yes /dev/sda                  # BIOS
dklilo install-uefi --yes --removable /mnt/target/boot/efi   # UEFI: the removable-media (fallback) loader
dklilo install-uefi --yes /mnt/target/boot/efi               # UEFI: and a boot entry in the firmware
dklilo check /mnt/target/boot/dklilo.conf           # every file named is there?
```

### GRUB (UEFI; the installer's route, not tried by hand)

```sh
mkdir -p /mnt/target/etc/default/grub.d
cat > /mnt/target/etc/default/grub.d/50-manual.cfg <<'EOF'
GRUB_DISABLE_LINUX_UUID=true
GRUB_DISABLE_LINUX_PARTUUID=false
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rootwait"
GRUB_DISABLE_OS_PROBER=false
EOF
chroot /mnt/target grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=FenrirOS
chroot /mnt/target update-grub
```

### systemd-boot (UEFI only; the installer's route, not tried by hand)

The ESP is `/boot` for this one (the kernel files move onto it); the installer's plan is in its source (`planSystemdBoot`). In short:
`bootctl install` in the chroot, then `gen-systemd-boot`, which writes the entries. Until this page has been run once by hand, prefer dklilo or GRUB.

## 8. Finish

```sh
sync
umount -R /mnt/target
reboot
```

Take the installation medium out when the screen goes dark.

## When it does not boot

Boot the live ISO again, mount the root as in step 2, bind `/dev`, `/proc` and `/sys` as in step 5, `chroot /mnt/target /bin/bash`, and look at the pieces:
`/etc/fstab` (UUIDs that match `blkid`), `/boot` (a kernel and the files `dklilo check` names), and the boot loader's own file. The installer's log of a
failed run is kept in `/var/log/fenriros-install-failed.log` on the new root, if it got that far.
