# The dedicated build server (plan, 2026-12-09; public with Caddy since 2026-12-14)

Written before the machine is assembled, and changed on 2026-12-14 from a private server (nginx on a LAN port) to a public one: Caddy serves the
package repository and the site on 80 and 443 (below). Nothing here has been built or run: the image (`images/buildserver.toml`) and the config package
(`packages/b/buildserver-config`) are written from the sources and the existing recipes; the first install will find mistakes, and this page says what
was checked and what was not (the end). The existing `images/buildpc.toml` is the system of the development PC (Ryzen, desktop); this is a different machine.

**Update 2026-12-15:** the plan is now to keep the build server private (no public ports, reached over ssh and the VPN) and to serve the repository and the site from a separate web server. The maintainer's private plan for the move says which parts of this page change.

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

**Update 2026-12-22: the drive itself moves.** The 1.8 TB NVMe of the development PC (`/mnt/dkbuild`, ext4, about 730 GB used) goes into the build server, so there is nothing to copy:
`repo/` and `out/` keep their hard links because they stay on one filesystem. Mount it by label or UUID with `nofail` at `/srv/dkbuild` (keep ext4; no `mkfs` on that disk), and
check that `dakota`'s uid is the same on both machines, or `chown -R` once. The adapter holds two NVMe drives: **two drives on one PCIe slot need the board to split the slot
(bifurcation), or an adapter with its own switch chip**; a board from the Windows 7 era usually cannot split, so the second drive may not show up at all. Look at `lsblk` and
`nvme list` before relying on it. Neither drive can boot a board without NVMe boot support: the system stays on the SATA SSD.

The rsync below is for the other case (copying the tree over a network, with the development PC kept as it is): keep hard links and extended attributes (`repo/` has hard links to `out/`):
`rsync -aHAX --numeric-owner --info=progress2 /mnt/dkbuild/ build-server:/srv/dkbuild/` (stop any build first). Take the signing key (`keys/`) with
it, and keep a backup of the private key that is offline and encrypted (as today).

## What the image holds

`dkbuild image images/buildserver.toml` makes `out/buildserver/buildserver.iso`: a text-console live disc, installed with `sudo dkinstall`.

- The base system, `dksysconf`, the kernel with `kernel-keep` and `dkinitramfs`, all firmware, microcode.
- **To build:** `base-devel`, GCC, Zig 0.17.1, Rust, Go, Python, `patch`, `git`, `xorriso`, `squashfs-tools`, `mtools`, `syslinux`, QEMU (the ISO tests), `tmux`, `rsync`.
  `docs/setup-ubuntu.md` lists what `dkbuild` needs on a host by Ubuntu name; the package names are the same idea.
- **To test:** what `tests/` and the scripts in `contrib/` and `tools/` run, so the whole suite runs here: `dksh`, `shellcheck`, `edk2-ovmf`, `swtpm` and `python-pexpect` (the ISO
  boot and install tests in QEMU; `buildserver-config` r4 depends on QEMU, `edk2-ovmf` and `python-pexpect`, so a server set up another way gets them too), `nmap` (ncat), `dosfstools`, `sbsigntools`, `cpio`, `mdadm`, `lvm2`, `cryptsetup`, `e2fsprogs`, `zine`, `nodejs`, `jq`, `llvm-clang` and `gh`.
- **The server:** firewalld, SELinux with the targeted policy, Caddy, chrony, cron, `buildserver-config`.
- **The machine:** btrfs-progs, smartmontools, lm-sensors, nvme-cli, hdparm, pciutils, htop, ncdu and so on.
- **Not in it:** a desktop, a greeter, NetworkManager (dhcpcd gives the address), and any key or password. Do not copy the signing key into an image.

Services enabled: udevd, modules, sysctl, dhcpcd, syslogd, crond, chronyd, firewalld. `sshd` is enabled by the installer's SSH screen. **Caddy is installed but not
enabled**: its first start asks Let's Encrypt for certificates, which needs DNS and the router ready; `contrib/build-server-setup.dksh --enable` (below) enables it.

## Security, as configured

- **ssh by key only.** `buildserver-config` installs `/etc/ssh/sshd_config.d/00-buildserver.conf`: public keys, no passwords of any kind, no root, only the
  group `wheel`, three tries, no forwarding. In the installer's SSH screen choose a key and paste your public key (the installer writes it to
  `~/.ssh/authorized_keys`); give the user a locked password. `00-` is read before the installer's own `10-dkinstall.conf`, and sshd takes the first value.
- **firewalld.** The machine is reachable from the internet on purpose, so the firewall opens only what is served: `80/tcp` and `443/tcp` (Caddy) and the
  `ssh` service, in the `public` zone, and refuses the rest. `contrib/build-server-firewall.dksh --repo-https` (run by the setup script) makes exactly that and
  lists anything else that is open (`--prune` closes it). The router forwards only 80 and 443 to this machine (and 22 if ssh from outside is wanted: keys only,
  as above). Check with `firewall-cmd --list-all`. (The earlier design, a zone `buildserver` with target DROP for private networks and the default zone `drop`, is gone
  from `buildserver-config` r2: it would have dropped the public traffic.)
- **SELinux enforcing.** The installed system is enforcing. Two points: the web server may read only files labelled `httpd_sys_content_t`, which
  `buildserver-label` sets on `repo`, `site`, `keys` and `web-archive` under `/srv/dkbuild` (a rule with `semanage`, `restorecon` now and every hour from cron, because a file moved in from
  `work/` keeps its old label); and an ssh login must leave the daemon's domain, which needs `pam_selinux`: **`linux-pam` r2, `linux-pam-base` r2 and
  `openssh` r9 (written 2026-12-09) are required for this machine**. Without them a shell over ssh stays in `sshd_t` and has no job control (found by dksh).
- **Updates.** `apk upgrade` from its own repository; `dksysconf configs` and `dksysconf restarts` after an upgrade (docs/os/updating.md).

## Attacks and logs (fail2ban, audit)

A public server is scanned within minutes. In the first two hours of the development PC's public Caddy (2026-12-14) the access log held **517 failed requests from 102
addresses**: requests for `/.env`, `/.git/config`, `/config.json`, WordPress and PHP admin pages, many of them 20 to 40 requests in under a minute. The router's own filter
had stopped others before they reached the machine; this is what got through. The server answers in two layers, both in the package **`server-config`** (and the web part from the setup script):

- **fail2ban** (inert in its own package; the server image enables it) bans an address with a firewalld rich rule.
  - `sshd` (aggressive mode, from `/var/log/auth.log`): three failures or probes in ten minutes, four hours.
  - `recidive` (reads fail2ban's own log): three bans in a day, a week's ban from every port.
  - `caddy-probe` (Caddy's JSON access logs): one request for a file only a scanner asks for (`/.env`, `/.git`, `wp-login`, `phpmyadmin` ...), a day's ban.
  - `caddy-scan`: ten failed requests (400, 401, 403, 404, 405, 408, 414, 421) in ten minutes, an hour's ban. Both filters were run with `fail2ban-regex` over the real logs above and matched the scanners.
  - Never banned: the private ranges, and what you give to `contrib/build-server-setup.dksh --trusted "ADDR ..."` (your own public address, the office). Without it your own testing from outside can get you banned; `fail2ban-client set JAIL unbanip ADDR` undoes a ban, `fail2ban-client status JAIL` lists them.
- **Logs worth reading:** sshd logs at `VERBOSE` (the fingerprint of the key that logged in, each failed try with its address) to `/var/log/auth.log`; Caddy writes one JSON line per request to
  `/var/log/caddy/repo-access.log` and `site-access.log` (rolled at 50 MiB, twenty kept, ninety days); syslog files keep 10 MiB and twenty old ones (the system default is 1 MiB and five);
  fail2ban's own log and the build services' logs are rotated by logrotate; **auditd** (`/var/log/audit/audit.log`, read with `ausearch` and `aureport`) records changes to accounts, sudoers, ssh and its keys, the firewall,
  fail2ban, the services, the clock, kernel modules, the package database and the SELinux policy, plus the SELinux denials. Time comes from chrony, so the lines can be put in order.
  Quick looks: `tail -f /var/log/auth.log`, `fail2ban-client status`, `ausearch -m avc -ts recent`, `jq -r '.request.remote_ip' /var/log/caddy/site-access.log | sort | uniq -c | sort -rn | head`.
- Not done yet: sending the logs off the machine (a second copy that an intruder cannot edit), and alerts (mail or a message when a ban or an audit rule fires). Written and tested here only as far as the filters and the file contents; the jails, auditd and its rules have not run on a FenrirOS machine.

## Package sets (server stacks)

`images/package-sets.txt` lists the groups the installer offers on its packages screen (Caddy web server, PostgreSQL, Incus, podman, Samba, NFS, Unbound, BIND, a native mail server of Postfix, Dovecot and Rspamd, Prometheus with Grafana, WireGuard, backups ...).
No stack needs Docker; a stack only installs packages and enables nothing. The installer reads the file from the repository: online installs fetch `https://repo.fenriros.dev/x86_64/packages-sets.txt` (the address is taken from `/etc/apk/repositories`),
and `dkbuild discs` copies the file onto the repo ISO for offline installs. After changing it, publish it with `cp images/package-sets.txt repo/x86_64/`. `dkbuild prune` leaves it alone.

## The server image

`images/server.toml` (image name `server`; `dkbuild image --date images/server.toml` keeps it as `out/archive/FenrirOS-v0-server-<stamp>.iso`) is the general server: the base system with ssh,
firewalld, SELinux, fail2ban, auditd, chrony, logrotate, ZFS and the disk and hardware tools, and **no desktop, no compilers and no open port but ssh**. It enables firewalld, fail2ban, auditd and audit-rules.
The standard server software is installed and **not enabled** (2026-12-28): Caddy and zine (web), mox (mail), prosody with prosody-modules, coturn and Converse.js
(XMPP), and docker (moby, docker-cli, compose, buildx). Each needs its configuration before `dinitctl enable NAME`, and a firewall opening
(`firewall-cmd --permanent --add-service=http` and so on): Caddy its Caddyfile, mox `mox quickstart`, prosody `/etc/prosody/prosody.cfg.lua` and certificates,
coturn `/etc/turnserver.conf` with a shared secret that prosody's mod_turn_external is given. `images/buildserver.toml` is the maintainers' machine: the same guard (`server-config`) plus the build tools, Caddy and `buildserver-config`.
Neither image has been built or booted.

## The package repository and the site (Caddy)

Caddy serves, read only, from `/srv/dkbuild`:

| Name | What | Folder |
|---|---|---|
| `https://repo.fenriros.dev/x86_64/Packages.adb` | the package repository (nothing else is served there) | `repo/` |
| `https://fenriros.dev/` and `www.` | the site: zine's output and the package browser data, made hourly by `buildserver-site` | `site/` |
| `https://fenriros.dev/archive/` | preserved images (the `dkrescue.iso` prototype, later the milestones), with a listing | `web-archive/` |

Caddy gets and renews the Let's Encrypt certificates itself; for that, DNS must point the three names at the machine (A records at the registrar) and the
router must forward 80 and 443 to it, **before** Caddy starts (a name that points elsewhere fails and counts against the hourly limit). Installed systems use
`https://repo.fenriros.dev/x86_64/Packages.adb` in `/etc/apk/repositories` (replace the test address in `images/dkde-devel.toml` and `target_repositories`
when you move to it; `tests/release-check.sh` fails while a test address is in an image) and need the repository's public key (`keys/*.pub`, from the
`fenriros-keys` package) in `/etc/apk/keys/`. The packages and the index are signed, so apk checks them whatever the transport. The development PC runs the
same setup today (`contrib/caddy/Caddyfile`, a systemd user unit); the server's Caddyfile is `contrib/build-server/Caddyfile.in` with the names filled in.
While a world build runs, the index changes and old files are pruned: a client can briefly see an index that names a file that is gone. Serving a published copy
of `repo/` instead of the live one is the next step before real users.

## The build status (fenriros.dev/packages/status/)

`dkbuild pkg` and `dkbuild world` write `work/status/status.json` when a build starts and when one ends (`src/status.zig`):
what builds now, what the run still plans and what is queued, the last 100 results (a failed build with the last 40 lines of
its log, never the whole log), and a check of the repository: every dependency in `Packages.adb` that no package provides,
with the packages that need it (read with the apk of `rootfs/dkrescue`, after a build at most every two minutes). The file
is replaced whole (`.part`, then a rename), so a reader never sees half of it; results carry over from one run to the next.

Some dependencies stay missing for months (a package that needs electron or wine, not built yet). So when a world run ends, what
is missing then is kept as `known_missing`, and the checks after it mark a missing dependency `new` only when it is not on
that list, or when it is a soname that moved (`so:libicuuc.so.78` missing while `so:libicuuc.so.79` is there). `new_broken`
counts the packages with a new one; that, not `broken`, is what the page warns on.

Caddy serves that one file at `/status/status.json` of the repository address (`Caddyfile.backend.in` and `Caddyfile.in`:
any origin may read it, `Cache-Control: no-cache`), and the site's page `/packages/status/` (fenriros-web,
`assets/status.js`) reads it every minute and says whether this is a good time to update: when packages need something no
package provides (a library has a new soname and what links it is not rebuilt yet), an upgrade can leave programs that do
not start. With SELinux, Caddy (`httpd_t`) reads only `httpd_sys_content_t`, so `install-dinit.sh` labels `work/status`
in its `dkbuild_repo` module, as it does the repository.

## The setup script and the services

`contrib/build-server-setup.dksh` (a dksh script, from the dkbuild tree) sets the machine up after the install. As root it prints a plan and changes nothing; `--apply`
does it, and a second run changes nothing that is already right:

```sh
sudo contrib/build-server-setup.dksh                      # the plan
sudo contrib/build-server-setup.dksh --apply --install    # make it; apk add what is missing
sudo contrib/build-server-setup.dksh --root /tmp/x        # look at the files it writes, into a folder, touching nothing
```

It makes the folders of `/srv/dkbuild`, the account `dkbuild` (with sub-id ranges: the sandbox needs them), `/etc/caddy/Caddyfile`, the firewall rules, the SELinux labels
and the dinit services below, and enables nothing unless `--enable` (caddy, firewalld, chronyd, crond) is given. It does not copy the signing key, clone the tree,
change DNS or the router, or start a build; it prints those steps at the end. Options: `--base`, `--user`, `--domain`, `--repo-host`, `--mem`, `--no-firewall`.

The services (`contrib/build-server/dinit.d/`, installed to `/etc/dinit.d/`):

| Service | What it does |
|---|---|
| `dkbuild-cgroup` | makes the control group `/dkbuild` with a memory limit (`/etc/dkbuild/cgroup.conf`, 26G by default: leave RAM for the system). An out-of-memory kill then takes one compiler (that package fails) and the machine lives. Stopping it kills what is left in the group. Needs cgroups v2 |
| `dkbuild-world` | `contrib/worldloop.dksh` as the build account, inside that group: prune, then `world --keep-going`, repeated until a pass has no failures. **Start it by hand** (`dinitctl start dkbuild-world`); enable it only if it should come back after a reboot. Logs: `work/world<n>.log` in the tree, and `/var/log/dkbuild-world.log` |

## Setting up the build on it

**The program comes from the checkout, not from the `dkbuild` package (2026-12-22).** The recipes are the git tree and `dkbuild` is built from the same tree with zig, so the two always
agree (the engine gains recipe options now and then, e.g. `cargopath=` and `npmskip=`, and a recipe that uses one fails with an older program). The `dkbuild` package is a
snapshot of GitHub's master pinned by hand, which lags the tree; it is useful on a machine that only runs the program, not on the one that builds. This needs everything committed **and pushed**: the server
can only clone what is on GitHub. Fetch-time tools beyond the ones in the image (a JDK and Gradle for `gradledeps`, `dotnet`, `dart`, `node`, `ruby`) run inside the build sandbox from the repository's own
packages; `dkbuild doctor` says if the host lacks one.

As the build user (`dakota`), after the install:

```sh
git clone https://github.com/BearzRobotics/dkbuild /srv/dkbuild/src   # or move the existing checkout
cd /srv/dkbuild/src && zig build --release=safe
./zig-out/bin/dkbuild doctor            # what this machine still lacks
./zig-out/bin/dkbuild bootstrap-root dkrescue.iso
```

Builds take days. On the development PC the world loop is a systemd user unit (`systemd-run --user --unit=dkworld`, see `contrib/worldloop.dksh`); FenrirOS has no
systemd, so on the server it is the dinit service `dkbuild-world` above (`dinitctl start dkbuild-world`; stop it with `dinitctl stop dkbuild-world`). `smartctl -a` on the
disks, `sensors` for temperatures: a machine that runs for days should be looked at. `chronyd` keeps the time (the build logs and signatures use it).

## gh without a desktop

`gh` (in the image) logs in without a browser on the server: it shows a one-time code, and you type it in a browser on any other device.

```sh
gh auth login --hostname github.com --git-protocol https --web
#   ! First copy your one-time code: ABCD-1234
#   Press Enter to open https://github.com/login/device in your browser...
```

Press Enter (there is no browser to open; gh says so and waits), open **https://github.com/login/device** on the PC or the phone, type the code and approve. gh then
finishes on the server. `gh auth setup-git` makes git use the same login for `git push` over https; `gh auth status` shows who is logged in.

Without a desktop there is no keyring (no Secret Service), so gh keeps the token in `~/.config/gh/hosts.yml`, readable by the build user only (mode 600; check it with
`ls -l ~/.config/gh`). Whoever can read that file can push as you: keep the build user's home closed, and if the server is ever given away or compromised, revoke the
token under GitHub's Settings, Applications (or `gh auth logout`). For a narrower token, make a fine-grained personal access token limited to the repositories the server
pushes to, and give it to gh on standard input instead of the code: `gh auth login --with-token < token.txt`, then delete `token.txt`.

## Managing it from another machine (ssh, no tools on the server)

The server is looked after from the development PC or the laptop over ssh. Nothing that drives it (no assistant, no remote-control agent) runs on the server itself: it
holds the build tree, the services and the logs, and is reached with a shell. What this takes:

- **Two accounts.** `dakota` (in `wheel`) is the administrator; `dkbuild` is the account the builds run as (the setup script makes it, with sub-id ranges for the sandbox). Nobody logs in as `root`:
  the server's `sshd_config.d/00-buildserver.conf` already says `PermitRootLogin no` and keys only (`PasswordAuthentication no`).
- **A key per machine you log in from.** On each: `ssh-keygen -t ed25519`, then put the public key in `~dakota/.ssh/authorized_keys` on the server (`ssh-copy-id`, or paste it once at the install's
  SSH screen). Each key is revocable by deleting its line. Keep the private keys on the machines, in `ssh-agent`, with a passphrase.
- **Only through the tunnel.** Once a WireGuard tunnel is up (`contrib/wireguard-setup.dksh`), ssh is not forwarded on the router at all: close it to everything but the home network and the tunnel with
  `sudo contrib/build-server-firewall.dksh --ssh-from 192.168.1.0/24 --apply` (`--ssh-from` takes one network; tunnel traffic is masqueraded onto the LAN by the gateway, so it arrives from a LAN address and the same rule covers it). Both the LAN and the tunnel ranges are on fail2ban's never-ban list, so a mistyped key from you cannot lock you out; a stranger cannot even reach the port.
- **`~/.ssh/config` on the laptop:**

```
Host buildserver
    HostName 192.168.1.NNN        # the server's reserved LAN address (through the tunnel when away)
    User dakota
    IdentityFile ~/.ssh/id_ed25519
```

- **sudo without a password, for named commands only,** if you want routine care without typing it each time: a file in `/etc/sudoers.d/` listing `dinitctl`, `apk` and `fail2ban-client`
  for `dakota`, never `ALL`. Everything else asks for the password.
- **Everyday commands** (all over `ssh buildserver '...'`):
  `dinitctl list`, `dinitctl start|stop dkbuild-world` (the build loop, started by hand), `tail -f /srv/dkbuild/work/world.log`, `less -R` on the same file,
  `dkbuild` (the TUI, `contrib/dkbuild-tui.dksh`, inside `tmux` so it survives the connection), `fail2ban-client status`, `smartctl -a /dev/sda`, `sensors`, `df -h /srv/dkbuild`.
- **Copying results out:** `rsync -aHAX buildserver:/srv/dkbuild/out/archive/ ~/isos/` (ISOs), and the repository goes to the web server.

## Not checked

Everything about the server machine is unbuilt and untried: the image and `buildserver-config` r2 have not been built, no machine has booted them,
`buildserver-label` has not run, and the SELinux packages in the list above are not built yet. The setup script and the dinit services were tested only with `--root`
on a scratch folder (files written, second run changes nothing) and never run under dinit, with `useradd`, firewalld or SELinux. What does run today is Caddy on the development PC
(`contrib/caddy/Caddyfile`), serving the repository, the site and the archive over HTTPS. The sizes are from the development PC on
2026-12-09; the power figure and the PCIe speed are estimates; the CPU model is unknown.
