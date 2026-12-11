# Installing FenrirOS by hand

For when `dkinstall` does not work (a bug, a layout it does not offer), or when you want to know and control every step. These are the steps
the installer runs, in the same order, written as commands.

You need: the live ISO booted (`dkde-devel` or `rescue`), a root shell (`sudo -i`; the live user is `live`, no password), and the disk you will erase.
Everything below uses `/dev/sda` and `/mnt/target` (and the layout of step 1); use your own names. **This erases the disk.** `lsblk` first.

Beside Windows or on a disk you keep, skip the erasing and make only the partitions you need (dual-boot.md).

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

### Other root file systems

Replace the `mkfs.ext4` and root `mount` lines. With dklilo, XFS and ZFS also need a separate ext4 `/boot`: make four partitions (add
`size=2GiB, type=0fc63daf-8483-4772-8e79-3d69d8477de4` before the root line), run `mkfs.ext4` on the third and mount it at `/mnt/target/boot` before the
EFI System Partition at `/mnt/target/boot/efi`.

**btrfs**, with subvolumes:

```sh
mkfs.btrfs -f /dev/sda3
mount /dev/sda3 /mnt/target
for v in @ @home @snapshots @cache @log; do btrfs subvolume create /mnt/target/$v; done
umount /mnt/target
mount -o subvol=@ /dev/sda3 /mnt/target
mkdir -p /mnt/target/home /mnt/target/.snapshots /mnt/target/var/cache /mnt/target/var/log
mount -o subvol=@home /dev/sda3 /mnt/target/home
mount -o subvol=@snapshots /dev/sda3 /mnt/target/.snapshots
mount -o subvol=@cache /dev/sda3 /mnt/target/var/cache
mount -o subvol=@log /dev/sda3 /mnt/target/var/log
```

Give each its own `fstab` line with `subvol=`, and add `rootflags=subvol=@` to the kernel command line.

**XFS:** `mkfs.xfs -f /dev/sda4`. For GRUB add `-i nrext64=0,exchange=0 -n parent=0`.

**ZFS** (the `dkde-devel` ISO), on the fourth partition:

```sh
modprobe zfs
zpool create -f -o ashift=12 -O compression=lz4 -O acltype=posixacl -O xattr=sa -O relatime=on -O mountpoint=none \
    -R /mnt/target rpool /dev/disk/by-partuuid/<partition id>
zfs create -o mountpoint=none rpool/ROOT
zfs create -o mountpoint=/ -o canmount=noauto rpool/ROOT/fenriros
zfs mount rpool/ROOT/fenriros
zfs create -o mountpoint=/home rpool/home
```

After step 3: `zgenhostid -f -o /mnt/target/etc/hostid`, enable the `zfs` service, leave the root out of `fstab`, and use `root=ZFS=rpool/ROOT/fenriros`.
The initramfs (step 6) is required.

**Encryption:** make a separate `/boot` as above, then `cryptsetup luksFormat /dev/sda4` and `cryptsetup open /dev/sda4 root`, and use
`/dev/mapper/root` as the root device. Add `rd.luks.name=<UUID of sda4>=root root=/dev/mapper/root` to the kernel command line. The initramfs is required.

## 3. Copy the system

The installer unpacks the live system's image onto the new root; you do the same:

```sh
unsquashfs -f -d /mnt/target /run/live/medium/live/rootfs.sfs
```

This takes a few minutes.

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
chroot /mnt/target useradd -m -G wheel,video,render,audio,input,cdrom,plugdev,dialout,lp,kvm -s /usr/bin/dksh alice
chroot /mnt/target passwd alice
chroot /mnt/target userdel -r live
sed -i 's| --autologin live | |' /mnt/target/etc/dinit.d/tty1
rm -f /mnt/target/etc/dinit.d/dkinstall-auto /mnt/target/etc/dinit.d/boot.d/dkinstall-auto /mnt/target/usr/lib/dinit.d/dkinstall-auto
echo '%wheel ALL=(ALL:ALL) ALL' > /mnt/target/etc/sudoers.d/00-wheel   # the installer checks it first: visudo -c -f
chmod 440 /mnt/target/etc/sudoers.d/00-wheel
```

On a desktop image also remove the `[initial_session]` section from `/mnt/target/etc/greetd/config.toml`, so nobody is logged in automatically. The
`sudoers` line replaces the live disc's password-free rule: do not skip it. Remove what only the live disc needs:

```sh
chroot /mnt/target apk del dkinstaller live-initramfs
```

## 6. The initramfs

```sh
chroot /mnt/target dkinitramfs --name "$(ls /mnt/target/usr/lib/modules | sort -V | tail -n 1)"
```

This writes `/boot/initrd.img-<kernel>`. A plain ext4 root can boot without it (`root=PARTUUID=... rootwait`); encryption, ZFS and `root=UUID=` need it
(initramfs.md).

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

### GRUB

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

For BIOS use `grub-install --target=i386-pc /dev/sda` instead.

### systemd-boot (UEFI only)

The EFI System Partition becomes `/boot`, so move the kernel files onto it. Make the initramfs (step 6) first.

```sh
umount /mnt/target/boot/efi
mkdir -p /tmp/esp && mount /dev/sda2 /tmp/esp
cp -r /mnt/target/boot/. /tmp/esp/ && rm -rf /mnt/target/boot/*
umount /tmp/esp && mount /dev/sda2 /mnt/target/boot
sed -i 's|/boot/efi |/boot     |' /mnt/target/etc/fstab
chroot /mnt/target bootctl install --esp-path=/boot
chroot /mnt/target gen-systemd-boot
```

## 8. Finish

```sh
sync
umount -R /mnt/target
reboot
```

Take the installation medium out when the screen goes dark.

## When it does not boot

See recovery.md: boot the live ISO, mount, `chroot`, and check `/etc/fstab` against `blkid`, the files `dklilo check` names, and the loader's configuration.
