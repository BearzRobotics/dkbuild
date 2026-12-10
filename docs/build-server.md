# The dedicated build server (plan, 2026-12-09)

Written before the machine is assembled. Nothing here has been built or run: the image (`images/buildserver.toml`) and the config package
(`packages/b/buildserver-config`) are written from the sources and the existing recipes; the first install will find mistakes, and this page says what
was checked and what was not (the end). The existing `images/buildpc.toml` is the system of the development PC (Ryzen, desktop); this is a different machine.

## The machine

An old desktop board from the Windows 7 era with an i7 and 48 GB of RAM, to run 24 hours a day so that builds do not compete with other work. What
it needs: a power supply, a graphics card (a cheap one: the board or CPU has no video output of its own, and it is only for the installer, the BIOS
and emergencies; the server runs without a screen), a case (a 2-panel network rack holds it).

- **CPU model.** Run `lscpu` once it boots. FenrirOS packages are built for plain `x86-64`, so any 64-bit i7 runs them. The old CPU is slower and
  the kernel's protections against Spectre-type bugs cost it more than a new one; expect builds to take longer than on the Ryzen, not to fail.
- **Firmware.** Probably BIOS (CSM), maybe an early UEFI. `dkinstall` installs the boot loader either way (dklilo reads `/boot` itself). Set the SATA
  controller to AHCI. Such a board **cannot boot from NVMe**: boot from a SATA disk.
- **Network.** Realtek, Intel, Marvell and Broadcom Ethernet chips are in the kernel (`r8169`, `e1000e`, `sky2`, `tg3`). The image has every firmware group.
- **Power.** An idle old i7 box draws roughly 60 to 100 W (an estimate, not measured here). A UPS is worth it for a machine whose builds run for days.

## Disks: the 120 GB SSD is for the system only

The build tree on the development PC today (`/mnt/dkbuild`): `work` 411 GB, `cache` 162 GB, `out` 101 GB, `repo` 15 GB, `rootfs` 9.5 GB,
`logs` 1.8 GB: about 700 GB. A 120 GB SATA SSD holds the system, not that.

| Disk | Use |
|---|---|
| 120 GB SATA SSD | the system (`/`, `/boot`, `/home`): the installer's first disk |
| the 1.8 TB NVMe, on a PCIe adapter | the build tree, mounted at `/srv/dkbuild`. A PCIe 2.0 x4 slot gives about 1.6 GB/s, plenty. The BIOS cannot boot it; the kernel can use it |

Buy an adapter that fits the slot you will use (x4 or larger; check the board's manual for which slots are real x4 and which share lanes with the
graphics card). Format the data disk btrfs (so that snapshots become possible when `dksysconf snapshot` exists) or ext4, and mount it with `nofail`:

```sh
mkfs.btrfs -L dkbuild /dev/nvme0n1p1
mkdir -p /srv/dkbuild
echo 'LABEL=dkbuild /srv/dkbuild btrfs noatime,compress=zstd,nofail 0 0' >> /etc/fstab
mount /srv/dkbuild && chown dakota:dakota /srv/dkbuild
```

To bring the build tree over from the development PC, keep hard links and extended attributes (`repo/` has hard links to `out/`):
`rsync -aHAX --numeric-owner --info=progress2 /mnt/dkbuild/ build-server:/srv/dkbuild/` (stop any build first). Take the signing key (`keys/`) with
it, and keep a backup of the private key that is offline and encrypted (as today).

## What the image holds

`dkbuild image images/buildserver.toml` makes `out/buildserver/buildserver.iso`: a text-console live disc, installed with `sudo dkinstall`.

- The base system, `dksysconf`, the kernel with `kernel-keep` and `dkinitramfs`, all firmware, microcode.
- **To build:** `base-devel`, GCC, Zig 0.17.1, Rust, Go, Python, `patch`, `git`, `xorriso`, `squashfs-tools`, `mtools`, `syslinux`, QEMU (the ISO tests), `tmux`, `rsync`.
  `docs/setup-ubuntu.md` lists what `dkbuild` needs on a host by Ubuntu name; the package names are the same idea.
- **The server:** firewalld, SELinux with the targeted policy, nginx, chrony, cron, `buildserver-config`.
- **The machine:** btrfs-progs, smartmontools, lm-sensors, nvme-cli, hdparm, pciutils, htop, ncdu and so on.
- **Not in it:** a desktop, a greeter, NetworkManager (dhcpcd gives the address), and any key or password. Do not copy the signing key into an image.

Services enabled: udevd, modules, sysctl, dhcpcd, syslogd, crond, chronyd, firewalld, nginx. `sshd` is enabled by the installer's SSH screen.

## Security, as configured

- **ssh by key only.** `buildserver-config` installs `/etc/ssh/sshd_config.d/00-buildserver.conf`: public keys, no passwords of any kind, no root, only the
  group `wheel`, three tries, no forwarding. In the installer's SSH screen choose a key and paste your public key (the installer writes it to
  `~/.ssh/authorized_keys`); give the user a locked password. `00-` is read before the installer's own `10-dkinstall.conf`, and sshd takes the first value.
- **firewalld.** The zone `buildserver` (target DROP) takes traffic from the private ranges (10/8, 172.16/12, 192.168/16, fe80::/10, fc00::/7) and
  allows ssh, TCP 8080 and ping; the default zone is `drop`, so the rest of the world gets no answer. Port forwarding on the router would defeat it:
  do not forward ports to this machine. Check with `firewall-cmd --list-all-zones`.
- **SELinux enforcing.** The installed system is enforcing. Two points: nginx may read only files labelled `httpd_sys_content_t`, which
  `buildserver-label` sets on `/srv/dkbuild/repo` (a rule with `semanage`, `restorecon` now and every hour from cron, because a file moved in from
  `work/` keeps its old label); and an ssh login must leave the daemon's domain, which needs `pam_selinux`: **`linux-pam` r2, `linux-pam-base` r2 and
  `openssh` r9 (written 2026-12-09) are required for this machine**. Without them a shell over ssh stays in `sshd_t` and has no job control (found by dksh).
- **Updates.** `apk upgrade` from its own repository; `dksysconf configs` and `dksysconf restarts` after an upgrade (docs/os/updating.md).

## The package repository

nginx serves `/srv/dkbuild/repo` read-only on port 8080, which is what the images' `repositories` line already uses:
`http://HOST:8080/x86_64/Packages.adb`. Replace the test address in `images/dkde-devel.toml` (and `target_repositories`) with this machine's name or
address when it is running. Publish the repository's public key (`keys/*.pub`) so that machines can trust it (`/etc/apk/keys/`). Plain HTTP is what the
LAN gets; the packages are signed. A certificate and port 443 are a later step, needed before anything leaves the LAN (`docs/` says a real host is needed
before a public release). `tests/release-check.sh` fails while a test address is in an image.

## Setting up the build on it

As the build user (`dakota`), after the install:

```sh
git clone https://github.com/BearzRobotics/dkbuild /srv/dkbuild/src   # or move the existing checkout
cd /srv/dkbuild/src && zig build --release=safe
./zig-out/bin/dkbuild doctor            # what this machine still lacks
./zig-out/bin/dkbuild bootstrap-root dkrescue.iso
```

Builds take days: run them in `tmux`, or as a dinit service. The development PC's world loop is `contrib/worldloop.sh`, started as a systemd user unit
there; FenrirOS has no systemd, so on the server use `tmux new -s world './contrib/worldloop.sh'` until a dinit service exists. `smartctl -a` on the
disks, `sensors` for temperatures: a machine that runs for days should be looked at. `chronyd` keeps the time (the build logs and signatures use it).

## Not checked

Everything on this page is unbuilt and untried: the image and `buildserver-config` have not been built, no machine has booted them, the firewall zone has
not been loaded (`firewalld` reads the XML only at start: look for a zone error in `/var/log/firewalld`), `semanage fcontext` in the
post-install and `buildserver-label` have not run, and the SELinux packages in the list above are not built yet. The sizes are from the development PC on
2026-12-09; the power figure and the PCIe speed are estimates; the CPU model is unknown.
