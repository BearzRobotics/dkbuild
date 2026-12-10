# Installing FenrirOS with the installer

Boot a live ISO (`dkde-devel`, `dkde`, `base`, `rescue`, `hyprland`) and run `sudo dkinstall` (the live user `live` has no password). The installer
(`dkinstaller`) is a text program: it **erases the disk you choose**, or uses partitions you pick. The by-hand version of the same steps is `docs/install.md`.

## What it asks, in order

1. Checks of the live system and the disk; the disk, then the partitioning (the whole disk, or manual and existing partitions; a Windows that stays is kept).
2. The root file system (ext4, ext3, ext2, btrfs or XFS) and the boot loader (dklilo by default, GRUB or systemd-boot as far as the live disc has the tools).
3. Hostname, root password, a user name and password, the time zone, the console keymap.
4. Optional screens: extra packages, services, SSH, network. A summary of what will be written, then the install.

From `dkinstaller` 0.0.9-rc.15 and rc.16 (written by its authors and unit-tested; **not yet checked from an ISO**, 2026-12-09):

- Drives other than the target are listed ("other drives"): a drive with data can be kept and mounted, a blank one can be used whole (formatted and owned by the first user), NTFS partitions can be mounted (the entry carries `nofail`, so an unplugged drive does not stop the boot).
- With the whole disk, dklilo and btrfs or ZFS, a "System snapshots" screen (on by default) chooses the layout that snapshots need: btrfs subvolumes `@`, `@home`, `@snapshots`, `@cache`, `@log`; ZFS datasets `home`, `var/log`, `var/cache`; a separate 2 GiB ext4 `/boot`. Unticking it writes `enabled = "no"` to `/etc/dksysconf/snapshots.toml`. The snapshots themselves are not built yet (updating.md).
- A clean-up of the installed system: the live disc's tools (`rescue-tools`, `dkinstaller`, `live-initramfs`), the boot loaders you did not choose, and `cryptsetup-initramfs` when the install is not encrypted are removed.

Afterwards: the user is in `wheel` (so `sudo` works), `video` and `render`; the keymap service is written; the boot loader is installed (UEFI: `dklilo install-uefi --yes`
on the mounted EFI System Partition; BIOS: `dklilo install-bios --yes DISK`) and `/boot/dklilo.conf` is written with `root=PARTUUID=...`. CPU microcode is loaded from
`/boot/microcode.img`. The SSH choice decides whether a password login is allowed: a 2026-12-02 install had root login with a password on (an installer-written
drop-in `/etc/ssh/sshd_config.d/10-dkinstall.conf`); keys are the default wanted for real systems (asked of dkinstaller).

An installed system has no package repository configured (updating.md).

## Checked

- The installer's own tests and ours (`tests/iso-install.py`, QEMU, BIOS and a disk with Windows) passed on `dkde-devel-20261202-0749` (35 checks) and
  `dkde-devel-20261208-2210` (72 install checks, 64 boot checks, enforcing reboot and power-off). 2026-12-08: ZFS, public-key encrypted ext4 and plain ext4 installs
  booted in QEMU with no workarounds.
- 2026-12-02: a real install of `dkde-devel-20261202-0749` on a GMKtec G3S (UEFI, one disk, dklilo): it booted to the desktop, and the services were up
  (`greetd`, `NetworkManager`, `crond`, `chronyd`, `bluetoothd`, `firewalld`, `zram-swap`).
- An older image installed on another machine (2026-12-01, `dklilo` entries but an old `dinit.d`) failed in dinit: that image predates the rebuild
  (`docs/uncle-logs-2026-12-02.md`). Not checked: the other file systems and loaders on real hardware, dual boot with a real Windows.
