# Installing FenrirOS by hand

For when `dkinstall` does not work (a bug, a layout it does not offer), or when you want to know and control every step. These are the steps
the installer runs, in the same order, written as commands.

You need: the live ISO booted (`dkde-devel` or `rescue`), a root shell (`sudo -i`; the live user is `live`, no password), and the disk you will erase.
Everything below uses `/dev/sda` and `/mnt/target` (and the layout of step 1); use your own names. **This erases the disk.** `lsblk` first.

Beside Windows or on a disk you keep, skip the erasing and make only the partitions you need (dual-boot.md).

The steps below are the installer's default path (whole disk, ext4, dklilo). Everything else it offers has a place in this page:

| In the installer | Here |
|---|---|
| Unused space, existing partitions, shrink Windows | "Other ways to partition" (step 1) |
| btrfs, XFS, ZFS, encryption, the snapshot layout | step 2 |
| Other drives, mount points and options, NTFS partitions | "Other drives and mount points" and "NTFS drives" (step 2) |
| Hostname and domain, time zone, keymap | step 4 |
| More users, the administrator box | step 5 |
| Services, SSH, network, SELinux, extra packages | steps 5a to 5e |
| Splash, text login and SELinux boot entries | step 7 |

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

### Other ways to partition

**Into unused space** (a computer that keeps Windows; UEFI and GPT only). The disk's own EFI System Partition is shared and **never formatted**; Windows Boot
Manager lives on it. Add one partition in the largest free stretch and leave everything else alone:

```sh
sfdisk --json /dev/sda                     # the table, with the unused stretches' sizes
sfdisk --append --wipe never --wipe-partitions always /dev/sda <<'EOF'
size=60GiB, type=0fc63daf-8483-4772-8e79-3d69d8477de4
EOF
```

`--append` puts it in the first free space that fits and `--wipe never` leaves the other partitions' signatures alone. With dklilo on XFS or ZFS add the
2 GiB `/boot` line before it, as below. Then skip `mkfs.vfat` in step 2 and mount the existing ESP at `/mnt/target/boot/efi`; the ESP needs to be at least
100 MiB (256 MiB with systemd-boot, which keeps the kernels on it).

**Existing partitions** (you made them with `cfdisk` or `fdisk` first). Nothing is created or resized. Check the types: the ESP is
`c12a7328-f81f-11d2-ba4b-00a0c93ec93b` and a BIOS boot partition `21686148-6449-6e6f-744e-656564454649`. One made as "Linux filesystem" by mistake is fixed with
`sfdisk --part-type /dev/sda 2 c12a7328-f81f-11d2-ba4b-00a0c93ec93b`. Leave an existing ESP unformatted, so other systems' boot loaders on it stay. A root that
already holds ext2/3/4, btrfs or XFS can be kept: skip its `mkfs` and step 3 copies the system over what is there (`unsquashfs -f`). Look first for the live
user's folder (`/home/live`, which step 5 deletes) and, if you add an SSH key, for an existing `.ssh` of your new user.

**Shrink Windows by hand.** The risky one: prefer Disk Management in Windows (dual-boot.md). **Never use `cfdisk`'s Resize on Windows**: it changes only the
partition table, and the NTFS file system is left larger than its partition. This is not a theory: a FenrirOS install made room that way, and Windows
could no longer boot, because NTFS still recorded its old size (`chkdsk` got it booting again, but files past the new end were probably overwritten). If you do shrink from Linux, in this order (`ntfs-3g` provides the tools), after
a full Windows shutdown with Fast Startup off, and with a backup:

```sh
ntfs-3g.probe --readwrite /dev/sda3        # 0 means it can be changed; hibernated or not cleanly shut down otherwise
ntfsresize --info /dev/sda3                # also says if it is marked for a disk check, and the smallest size
ntfsresize --no-action --size 200G /dev/sda3   # a dry run (the sizes here are examples)
ntfsresize --size 200G /dev/sda3           # the file system first...
echo ',201G' | sfdisk -N 3 /dev/sda        # ...then the partition (the start stays; keep it larger than the file system)
ntfsresize --info --force /dev/sda3        # the file system must still fit its partition
```

Stay at least 4 GiB above the smallest size `ntfsresize --info` reports. Do not repair anything from Linux (`ntfsfix`): if the volume is marked for checking, boot
Windows and run `chkdsk /f`. A BitLocker volume cannot be shrunk this way. The installer's own "Shrink Windows" does these steps (it was written after that failure, and it
refuses a partition that is smaller than its file system). It has been tried only on scratch image files so far, not yet on a real Windows installation: until then, a
backup matters more than usual.

**The snapshot layout** (btrfs or ZFS with dklilo, whole disk): `/boot` is its own 2 GiB ext4 partition, and the root has subvolumes (btrfs: `@`, `@home`,
`@log` for `/var/log`, `@cache` for `/var/cache`, `@snapshots` for `/.snapshots`, as in step 2) or datasets (ZFS: `rpool/ROOT/fenriros`, `rpool/home`,
`rpool/var` not mounted, `rpool/var/log`, `rpool/var/cache`). That lets `dksysconf snapshot` roll the root back without touching home folders or logs. To turn
snapshots off, put `enabled = "no"` in `/etc/dksysconf/snapshots.toml`.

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

### Other drives and mount points

Any partition from another drive (or another partition of the target disk) can be mounted by `fstab`. Two cases, **parents first** in both
(`/mnt/target/home` before `/mnt/target/home/alice/data`):

```sh
mkfs.ext4 -F /dev/sdb1 && mount /dev/sdb1 /mnt/target/home     # a new one: mount it now, so the copy in step 3 fills it
# a kept one (its files, owners and permissions stay): mount it only AFTER step 3
mount /dev/sdb2 /mnt/target/data
```

The installer copies with `unsquashfs -excludes` for what it keeps; mounting a kept partition after the copy has the same effect, because what the image has at that
path is then hidden, not written over it.

and give each a line in `fstab` (step 4), by UUID, with `blkid -s UUID -o value /dev/sdb1`:

```
UUID=<uuid>  /home      ext4  defaults,noatime         0 2
UUID=<uuid>  /data      ext4  defaults,noatime,nofail  0 2
```

- Without options the installer writes `defaults,noatime`, plus `nofail` for everything but `/boot`, `/var`, `/opt`, `/root`, `/home` and `/tmp`. `nofail` lets the
  system boot when a drive is missing; without it a missing drive stops the boot at `mount -a`. Try every option by mounting with it before you copy.
- A btrfs subvolume is `subvol=NAME` in the options. `/` takes options too (`rootflags=` on the kernel command line for btrfs, as in the btrfs example above).
- A drive you format for data (not under `/boot`, `/var`, `/opt`, `/root`, `/home` or `/tmp`) is given to your user: `chown alice:alice /mnt/target/data`.
- A drive with no partitions can be used whole: make a GPT with one partition first (`echo 'type=0fc63daf-8483-4772-8e79-3d69d8477de4' | sfdisk --label gpt /dev/sdb`).
- **Not allowed:** `/etc`, `/usr`, `/bin`, `/sbin`, `/lib*`, `/proc`, `/sys`, `/dev`, `/run` (needed before `fstab` is mounted), and anything under `/boot` that is
  not a partition of the target disk of at least 256 MiB. Do not mount anything at or under the home of the live user or your new user.
- With a separate `/var` or `/var/log`, the `filesystems` service cannot log where the mount hides it: its log goes to `/run/dinit-filesystems.log`. Also
  create an empty `/var/log` on the root: a service whose log directory is missing never starts.
- `/boot`, `/var`, `/opt` and `/root` are always formatted: the install writes there.

### NTFS drives

What the installer does with NTFS, and what to do by hand:

- **Looking.** While probing it reads each NTFS partition without changing it: the size in the boot sector, `ntfs-3g.probe --readwrite` (hibernated, or not shut down
  cleanly) and `ntfsresize --info` (marked for checking, smallest size). It never repairs: `ntfsfix` is never run.
- **Cut short.** If a partition is smaller than the NTFS file system in it (a Windows partition shrunk with `cfdisk`), the installer stops, unless that
  partition is being erased. Boot Windows and run `chkdsk /f`; files past the new end may be damaged already.
- **Keeping and mounting.** An NTFS partition can be **kept** and mounted, never formatted as NTFS (there is no `mkfs.ntfs`), and not as `/boot`, `/var`,
  `/opt`, `/root`, `/home` or `/tmp`. The installer never mounts it during the install; it only adds the `fstab` line:

  ```
  UUID=<uuid>  /windows  ntfs3  defaults,noatime,nofail,uid=1000,umask=022  0 0
  ```

  `ntfs3` is the kernel's NTFS driver, built in. `uid=1000` makes the files belong to the first user (use `id -u alice`), and `umask=022` lets everyone read them;
  Windows permissions are not enforced. `nofail` is required: a removable or hibernated Windows volume must not stop the boot. The fsck pass is `0`.
- **Hibernated or half shut down.** A volume that Windows left hibernated, or did not shut down cleanly (Fast Startup does this), must not be written. Start Windows,
  shut it down fully (`shutdown /s /t 0` in a prompt, or turn Fast Startup off: dual-boot.md), then mount it.
- **Shrinking** Windows to make room is above. **BitLocker** volumes can be neither shrunk nor read until unlocked in Windows.
- Without `ntfs3`, the `ntfs-3g` package mounts them too (`mount -t ntfs-3g`), through FUSE.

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
printf '127.0.0.1\tlocalhost\n127.0.1.1\tmyhost\n' > etc/hosts       # with a domain: 127.0.1.1  myhost.example.org myhost
ln -sf ../usr/share/zoneinfo/America/Chicago etc/localtime
rm -f etc/machine-id
```

The `fstab` above is for the default layout: add the lines of step 2's "Other drives" and any `subvol=` options. `UUID=` is right for ext4, btrfs and XFS. A ZFS root has
no line at all.

The time zone must be a file under `/usr/share/zoneinfo`. The live system has one boot-time service that sets the console keymap; `etc/dinit.d/keymap` and its link in `etc/dinit.d/boot.d/` are written by the installer from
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

Another user is another `useradd`; every user goes into the device groups (`video`, `render`, `audio`, `input`, ...), but only an administrator goes into `wheel`
(and so can use `sudo`). The first user also owns the SSH key (step 5b). On a desktop image also remove the `[initial_session]` section from
`/mnt/target/etc/greetd/config.toml` (and `nullok` from `/mnt/target/etc/pam.d/greetd`), so nobody is logged in automatically. The
`sudoers` line replaces the live disc's password-free rule: do not skip it. Remove what only the live disc needs:

```sh
chroot /mnt/target apk del dkinstaller live-initramfs
```

The installer removes more, after the copy: `/etc/dkinstaller`, the `rescue-tools` bundle (its tools stay), `cryptsetup-initramfs` unless the root is encrypted,
the boot loaders you did not pick (GRUB keeps only this firmware's platform package; `efibootmgr` stays), and `zfs` and `zfs-initramfs` when nothing uses ZFS
(`zfs-kmod` is built for one kernel and holds kernel upgrades back). Do the same with `apk del`, only for what you do not use.

## 5a. Services (dinit)

FenrirOS starts services with dinit. The `boot` service waits for everything linked in `/etc/dinit.d/boot.d/` (its `waits-for.d: boot.d` line), so **a service
starts at boot when it has a link there**. The service descriptions are files, one per service. Packages install theirs in `/usr/lib/dinit.d`; `/etc/dinit.d` is yours:
`boot` and `boot.d`, services you write, and a copy of a package's service that you changed (dinit looks in `/etc/dinit.d` first, so a file there with the same name
replaces the package's, and an upgrade does not overwrite it). The first comment line of a file is its label on the installer's services screen.

```sh
ls /mnt/target/usr/lib/dinit.d /mnt/target/etc/dinit.d /mnt/target/etc/dinit.d/boot.d   # what exists, and what starts
cd /mnt/target/etc/dinit.d
ln -sfn /usr/lib/dinit.d/cronie boot.d/cronie                      # enable a packaged service (note: the path inside the new system)
ln -sfn ../mydaemon boot.d/mydaemon                                # enable a service of your own, a file in /etc/dinit.d
rm boot.d/cronie                                                   # disable
```

On a running system the same is `dinitctl enable NAME` and `dinitctl disable NAME` (they make and remove the link, and `enable` starts it now); `dinitctl list`
shows what is up, `dinitctl start|stop|restart NAME` runs it for this boot only. `dinitctl --offline` works without a running dinit, with `-d DIR` for the
service directory (not tried here). Packages that install a service do not link it: that is yours to decide.

- **Keep the ones that boot needs**: `tty1`, `udevd`, `rcboot` and the file system services are pulled in by `boot` and by each other, not by `boot.d`. Do not delete
  files from `/usr/lib/dinit.d` or `/etc/dinit.d` to "turn a service off"; remove its link.
- **A service whose dependency is missing stops the boot** ("could not load dependency"): the dkde image's `cupsd` needs `avahi-daemon`, for example. Enable the
  dependency first, or leave it off.
- **Two services on one console clash.** `dkconsole`'s `dktty2` to `dktty9` replace the agetty `tty2` to `tty9`: `rm boot.d/tty2; ln -s /usr/lib/dinit.d/dktty2 boot.d/dktty2`.
  `tty1` stays agetty.
- **Servers that listen on the network** (`sshd`, `cupsd`, database and web servers) are the ones to think about before enabling.

### Writing a service file

A file in `/etc/dinit.d` (mode 0644; packages use `/usr/lib/dinit.d` for theirs) named after the service. `man dinit-service` has every setting. A background program that stays in the foreground:

```
# My daemon: the label shown on the installer's services screen
type = process
command = /usr/bin/mydaemon --foreground
restart = true
smooth-recovery = true
logfile = /var/log/mydaemon.log

depends-on: rcboot
waits-for: syslogd
```

| `type` | For |
|---|---|
| `process` | a program that stays in the foreground; dinit supervises it and `restart` restarts it |
| `bgprocess` | one that forks into the background (add `pid-file`) |
| `scripted` | a command that runs to completion, such as `keymap` (`loadkeys`); `restart = false`, and `stop-command =` if stopping needs work |
| `internal` | no process: only a group of dependencies, like `boot` |

Dependencies, one line each: `depends-on: X` (X must be up, and stays up while this runs; if it fails, this fails), `depends-ms: X` (X must have started once),
`waits-for: X` (start X first, but a failure of X does not stop this one), `waits-for.d: DIR` (every link in DIR is a `waits-for`). `before:` and `after:` order
without requiring. Choose a base for the service to sit on: `rcboot` (file systems mounted, devices ready), `loginready` (up to the point where logins are
allowed), `rootrw` (the root is writable), `syslogd`, `udevd`, `networkmanager`/`dhcpcd` for the network. A service that writes to a log file needs the directory.
Then enable it as above. On a running system, start it by hand first: `dinitctl start mydaemon`; `dinitctl status mydaemon` says why it stopped, and a file with an error
is reported when it loads. In the chroot dinit is not running, so a mistake shows only at the next boot: test the file on the live system first. A scripted example, as the installer writes it for the keymap
(`/etc/dinit.d/keymap`, linked from `boot.d/keymap`):

```
type = scripted
command = /usr/bin/loadkeys -q us /usr/share/keymaps/fenriros/ctrl-altgr-fn.map
restart = false

depends-on: rcboot
```

Change `us` for your map. This is the file the installer rewrites with your keyboard choice; skip it and the console keeps the kernel's default map.

## 5b. SSH

Only if you enabled the `sshd` service (5a); it is not on by default. The installer's settings go in a drop-in, not in `sshd_config`:

```sh
# /mnt/target/etc/ssh/sshd_config.d/10-dkinstall.conf
PermitRootLogin no                 # or prohibit-password, or yes
PasswordAuthentication yes         # no only if you give a key, or you lock yourself out
```

`sshd_config` needs the line `Include /etc/ssh/sshd_config.d/*.conf` (the installer adds it when it is missing). Make the host keys in the new system: `ssh-keygen -A -f /mnt/target`
(the `sshd-keys` service also makes missing ones at boot). Put your public key in `/mnt/target/home/alice/.ssh/authorized_keys` (directory mode 0700, file 0600,
owned by alice, inside the chroot: `chroot /mnt/target chown -R alice:alice /home/alice/.ssh`). Check the key first with `ssh-keygen -l -f key.pub`. Password
login off and no key is a lockout: the installer asks you to confirm it.

## 5c. Network

Nothing is needed for DHCP on a wired interface (the system's default). Otherwise, the format follows the network stack in the image:

- **NetworkManager:** a keyfile, mode 0600, in `/mnt/target/etc/NetworkManager/system-connections/`, such as `dk-eth0.nmconnection`:

  ```
  [connection]
  id=dk-eth0
  type=ethernet
  interface-name=eth0

  [ipv4]
  method=manual
  address1=192.168.1.20/24,192.168.1.1
  dns=1.1.1.1;

  [ipv6]
  method=auto
  ```

  For WiFi use `type=wifi`, a `[wifi]` section with `ssid=`, and `[wifi-security]` with `key-mgmt=wpa-psk` and `psk=`. Keep that file mode 0600: the passphrase is in it.
- **dhcpcd** (`/etc/dhcpcd.conf`): `interface eth0`, `static ip_address=192.168.1.20/24`, `static routers=192.168.1.1`, `static domain_name_servers=1.1.1.1`; WiFi also needs a
  `network={}` block in `wpa_supplicant.conf`.
- **Copy the live connection:** `cp -p /etc/NetworkManager/system-connections/NAME.nmconnection /mnt/target/etc/NetworkManager/system-connections/`.
- **No network:** disable the network services (5a: `networkmanager`, `wpa_supplicant`, `dhcpcd`). An enabled `sshd` then has nothing to listen on.

## 5d. SELinux

```sh
sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /mnt/target/etc/selinux/config      # or permissive, or disabled
ln -sfn /usr/lib/dinit.d/selinux /mnt/target/etc/dinit.d/boot.d/selinux                      # the service loads the policy at boot
```

The installer defaults to enforcing. The policy is loaded by the `selinux` service (`load_policy -i`) and, before init, by a dkinitramfs hook (step 6). Without the
service the mode has no effect and the system boots with SELinux off. Then label the new system's files:

```sh
setfiles -F -r /mnt/target -e /mnt/target/proc -e /mnt/target/sys -e /mnt/target/dev -e /mnt/target/run \
    /mnt/target/etc/selinux/targeted/contexts/files/file_contexts /mnt/target
```

`setfiles` does not cross into another file system: run it again, or add the path to the command, for every other one mounted there (a separate `/boot` or `/home`, the ZFS
`/home`). With the policy but no `setfiles`, `touch /mnt/target/.autorelabel` instead (relabelled at the first boot). If labelling fails, set `SELINUX=permissive`,
or the system boots enforcing with unlabelled files. selinux.md has the rest.

## 5e. Extra packages

From a repository medium (a disc or drive with `apks/x86_64/` and its `Packages.adb`, and the public key beside it), without the network:

```sh
mount /dev/sr0 /mnt/cdrom
apk --root /mnt/target --no-network --no-progress --repositories-file /dev/null \
    --repository /mnt/cdrom/apks/x86_64/Packages.adb --keys-dir /mnt/cdrom/keys add PACKAGE...
```

Check the key's SHA-256 first if it is not one the image already trusts: the key decides where the packages may come from. To keep the repository, copy the key to
`/mnt/target/etc/apk/keys/` and put a line in `/mnt/target/etc/apk/repositories`. To upgrade at the same time, `apk --root /mnt/target upgrade` with the same options, **before** step 6:
a new kernel changes the file names step 7 writes. Online, `apk` uses the live `/etc/apk/repositories` and keys.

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

**Extra entries.** With `/usr/sbin/plymouthd` in the new system, add `splash` to the default entry's `append`. The installer also writes a safe entry (`nomodeset`), and, for
SELinux, a "(SELinux permissive)" entry with `enforcing=0`: copy the `image =` block, change `label`, and add the word to its `append` (recovery.md). A text-login
entry has `append = "ro quiet nosplash fenriros.text"`. When Windows stays, add `other = windows` with `label = Windows` (dual-boot.md). With a separate `/boot`
(XFS, ZFS, encryption, snapshots), the kernel paths are relative to that partition and `install-bios` gets `--config-partition`.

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
