# Migration to the build server: the master plan (2026-12-15)

One page for everything the move needs: what each machine becomes, what has to be built or written first, the order of the work, the network and DNS, the data, and what to check
at each step. Details live in the pages named at each step: `docs/build-server.md` (the build server and its services), `docs/wireguard.md` (the VPN), `docs/repositories.md`.
**Nothing in this plan has been run yet.** The server images, `server-config`, the setup script, the dinit services and the VPN script are written and tested only against stand-ins
and scratch folders; the first real install will find mistakes. Sections marked **Decision** are for you.

## The machines

| Machine | Today | Becomes |
|---|---|---|
| **beavercreek** (this PC, Ubuntu, 192.168.1.234) | development PC; runs `dkworld` (the builds) and Caddy (site and repository, public) | the development PC and a place to log in from. No builds, no public ports |
| **the closet server** (new parts: power supply, case, basic graphics, M.2 PCIe adapter, monitor, keyboard; the old i7 board with 48 GB) | not assembled | **the build server**: the build tree, the world loop, the signing key. Private: no public port; reached over ssh and the VPN. It is also the **VPN gateway** (one UDP port) |
| **the test machine** (192.168.1.157, **confirm this is the one**) | runs test installs of the ISOs | **the web server**: Caddy serving `fenriros.dev` (the site), `repo.fenriros.dev` (the package repository) and `/archive/` (preserved images) |
| **Origimagic** | spare | **the mail server and the XMPP chat server** |
| **the vault machine** (decided 2026-12-15: its own system, not beside the web server) | none | **Vaultwarden**, the password manager: home network and VPN only, no router port. For now it can run on the build server (`docs/vaultwarden.md`) |
| **the laptop** (192.168.1.175) | daily machine | the administrator's client: ssh, VPN, phone for the VPN too |

**Decision.** The build server builds and signs; the web server only *serves* what the build server hands it. That keeps the signing key and the build tree off the machine that faces the internet. A
compromised web server can then change what it serves but not sign a package; the price is a publish step (below).

## What changes in the plan of `docs/build-server.md`

That page (written 2026-12-09 and edited 2026-12-14) has Caddy and the public repository **on the build server**. This plan moves them to the web server. Follow-ups in the tree, none done yet:

1. `images/buildserver.toml`: drop `caddy`, keep `fail2ban`, `audit`, `server-config`, add `wireguard-tools` and `rsync`; the build server opens only ssh (from the LAN and the tunnel) and UDP 51820.
2. `packages/b/buildserver-config` and `contrib/build-server-setup.dksh`: no Caddy, no `repo.fenriros.dev` host; instead a `--publish-to HOST:DIR` setting for the publish step.
3. A new `contrib/caddy/Caddyfile` for the web server (the repository root and the site root are plain folders there, not `/stuff/git/...`), and the fail2ban Caddy jails (`contrib/build-server/fail2ban/`) go to that machine.
4. Jails and filters for the mail and XMPP servers (none written yet).

## Network, DNS and the router

The router maps a WAN port to the *same* LAN port on one machine, so each public port belongs to one machine. Give every machine a **DHCP reservation** first (a fixed address).

| Port | Goes to | Why |
|---|---|---|
| UDP 51820 | build server | WireGuard (the only way in for administration) |
| TCP 80, 443 | web server | the site, the repository, Let's Encrypt |
| TCP 25, 465 (or 587), 993 | Origimagic | mail in and out, IMAP over TLS |
| TCP 5222, 5269 | Origimagic | XMPP clients and servers |
| TCP 22 | **nobody: remove the forward** | ssh only through the VPN |

**Decision (443 is shared).** Webmail, XMPP file upload and WebSocket want HTTPS too, and only one machine can own 443. Plan: the web server's Caddy takes 443 and **reverse-proxies by host name** to
Origimagic on the LAN (`mail.fenriros.dev`, `chat.fenriros.dev` each to Origimagic's own HTTPS port). Certificates for the mail and chat daemons come from their own ACME (mox does it itself) or are copied from Caddy.

DNS (Porkbun) — the public address is the same for everything, so the existing A records stay; added:
- `A mail.fenriros.dev`, `A chat.fenriros.dev` (the static address), or `CNAME` to `fenriros.dev`.
- `MX fenriros.dev → mail.fenriros.dev` (**Decision:** the mail domain. `fenriros.dev`, or `dakotajkeeler.com`, which was transferred in November).
- `TXT` for SPF (`v=spf1 mx -all`), DKIM (the key the mail server generates), DMARC (`_dmarc`, start with `p=none`, move to `quarantine`).
- `SRV _xmpp-client._tcp` and `_xmpp-server._tcp` to `chat.fenriros.dev`, ports 5222 and 5269.
- **Reverse DNS (PTR) for 162.246.113.4** must be `mail.fenriros.dev`: only the address's owner (your ISP) can set it; ask them. Mail from an address with no matching PTR is often refused.
- **Port 25.** Many home ISPs block inbound and outbound 25. Test before building anything (`nc -vz some-mail-host 25` from outside, and ask the ISP); if it is blocked the mail server cannot work from home and a relay is needed.

## Split DNS: one repository name, a local answer at home

Servers that never leave the network should not pull their packages over the internet, and the desktop and the laptop, which do travel, should still use the public name. One setting does both:
**the home DNS answers `repo.fenriros.dev` (and `fenriros.dev`) with the web server's LAN address.** Everything keeps one `/etc/apk/repositories` line,
`https://repo.fenriros.dev/x86_64/Packages.adb`, and the name resolves to wherever the machine is:

- At home the name points at the web server's LAN address, so the traffic stays in the house, and the certificate is still valid (the same name, served by the same Caddy).
- Away (the laptop on other wifi, the desktop at a friend's) the public DNS answers with 162.246.113.4 and nothing needs changing.
- It also fixes the router not looping a request for its own public address back in (`curl https://fenriros.dev` from inside the house times out today), so browsers and `apk` on the LAN reach the site at all.

How to set it, in order of effort: (1) a "local DNS" or "host override" entry on the router, if it has one: `repo.fenriros.dev` and `fenriros.dev` to the web server's LAN address; (2) otherwise run
`unbound` (built; the "DNS resolver (Unbound)" stack) on a server and hand its address out as the DNS server in the router's DHCP settings, with `local-data: "repo.fenriros.dev A 192.168.1.NNN"`
(and the same for `fenriros.dev`, `www.fenriros.dev`); (3) a one-line `/etc/hosts` entry on a single machine, for a test. The VPN's `DNS = 10.44.0.1` line (`docs/wireguard.md`) gives the same answer
to a laptop connected from away, if you want it to use the home copy through the tunnel.

Notes: do not list the LAN address and the public name as **two** repositories on one machine: if one is unreachable `apk update` complains and can fail. Until the web server exists, the local answer would
be beavercreek's address (192.168.1.234); it becomes the web server's at step F. `apk` over plain `http://192.168.1.NNN/...` also works on the LAN (the index and every package are signature-checked, so tampering is
caught), but needs an HTTP-only Caddy site because Let's Encrypt cannot certify an address; split DNS avoids that. The build server needs none of this: its own `repo/` is a file path, `/srv/dkbuild/repo/x86_64/Packages.adb`.

## Package readiness (state of `repo/x86_64` on 2026-12-15)

| Needed for | Package | State |
|---|---|---|
| web server | `caddy`, `certbot`, `rsync`, `fail2ban`, `firewalld`, `audit`, `logrotate`, `sysklogd`, `chrony`, `openssh` | built |
| all servers | `server-config` (ssh logging, fail2ban sshd and recidive, log retention, audit rules) | **recipe only: not built** |
| build server | `buildserver-config` (older release), the SELinux set, ZFS, `smartmontools`, `nvme-cli`, `lm-sensors` | built (rebuild for r3) |
| VPN | `wireguard-tools` | **recipe only: not built**. Kernel module is in `linux` (`CONFIG_WIREGUARD=m`) |
| OpenVPN (fallback) | `openvpn`, `easy-rsa`, `networkmanager-openvpn` | **recipes only: not built** |
| site | `zine`, `dkpkgs` | `dkpkgs` built; `zine` **recipe only** (the site is built with the tool on this PC) |
| mail | `mox` (SMTP, IMAP, DKIM, DMARC, ACME, webmail in one program) | **recipe only: not built**. The alternative stack: `postfix`, `dovecot` (built), `rspamd`, `roundcube`/`snappymail`: also not built; **no recipes for `opendkim` or `opendmarc`** |
| XMPP | `prosody` (and its Lua libraries, `lua5.4-socket` and others), `coturn` for calls (built) | **prosody not built**. No `ejabberd` recipe |
| DNS resolver (optional) | `unbound` | built |

**Decision (mail software).** `mox` is one program that does all of SMTP, IMAP, DKIM, DMARC, SPF, MTA-STS and certificates, with a webmail and an admin page: one thing to run, one thing to patch. The
postfix+dovecot+rspamd stack is the traditional one and needs two more recipes (`opendkim`, `opendmarc`). I would use `mox`. Neither runs Docker.

The world pass in progress builds what has a recipe; the first install of each server will show what else it wants.

## Order of the work

Each step is something you can stop after, with beavercreek still serving, so nothing goes dark.

**A. Before the hardware (software, mostly mine):**
1. Let the world pass finish (brave, electron, the rest). Then `zig build` a new `dkbuild` (new ISO names, package sets in `dkbuild discs`) and the next pass with the failures fixed (abiword, ardour, cockpit, chromium, cef, biometryd).
2. Build `server-config`, `wireguard-tools`, `mox`, `prosody` (the next pass does it) and the images `images/server.toml` and `images/buildserver.toml` (after the follow-ups above); boot each in QEMU with UEFI and BIOS.
3. Copy `images/package-sets.txt` to `repo/x86_64/` after any change (already done today).
4. Set up the split DNS (section above) when the router or Unbound is ready; it can be done before the move.

**B. Build the closet server:** assemble (power supply, graphics card, case, the M.2 adapter with the 1.8 TB NVMe). Firmware: AHCI for the SATA disk; the board **cannot boot from NVMe**, so the system goes on the 120 GB SATA SSD and the NVMe is the data disk at `/srv/dkbuild`
(`docs/build-server.md`, "Disks"). Install from the `buildserver` ISO with `sudo dkinstall`, choose **ssh by key** at the SSH screen and paste the laptop's public key. Set a DHCP reservation.

**C. First boot:** `sudo contrib/build-server-setup.dksh` (the plan), then `--apply --install`. The first live run of that script is the real test of it. Check `fail2ban-client status`, `dinitctl list`, `ausearch -m avc -ts recent` (SELinux denials).

**D. VPN (`docs/wireguard.md`):** `sudo contrib/wireguard-setup.dksh init --endpoint fenriros.dev --apply`, then `add laptop`, `add phone`. Forward **UDP 51820** to the build server. Test from the phone on mobile data: the tunnel, then `ping` the LAN, then ssh. Only then remove the router's TCP 22 forward and run `contrib/build-server-firewall.dksh --ssh-from 192.168.1.0/24 --apply`.

**E. Move the build tree:** stop `dkworld` on beavercreek, then `rsync -aHAX --numeric-owner --info=progress2 /mnt/dkbuild/ buildserver:/srv/dkbuild/` (hard links: `repo/` shares files with `out/`; about 700 GB, so over gigabit about two hours).
Take `keys/` (the signing key) over a trusted path; keep the offline encrypted backup of the private key as today, and **never put it in an image**. Clone the tree, `zig build`, `dkbuild doctor`, a small build to prove it, then `dinitctl start dkbuild-world` by hand.

**F. The web server (the test machine):**
1. Install from `images/server.toml`, add `caddy` (a package set in the installer, or `apk add caddy`). Reservation; forward 80 and 443 here.
2. A Caddyfile like `contrib/caddy/Caddyfile` with the repository, the site and the archive paths as plain folders. Copy `contrib/build-server/fail2ban/` (the Caddy jails) and run `contrib/build-server-setup.dksh`'s fail2ban part, or by hand.
3. **The publish step** (from the build server; the two channels are two folders, `unstable/` from `repo/` and `stable/` from `stable/current`, see `docs/repositories.md`): `rsync -aH --delay-updates --exclude Packages.adb repo/x86_64/ web:/srv/repo/unstable/x86_64/` and then the signed index `Packages.adb` **last** (the same for `stable/current/x86_64/` into `/srv/repo/stable/x86_64/`; the old `/x86_64/` address on the web server is a link to `unstable/x86_64`), so a client never sees an index for packages that are not there yet.
   The site: `tools/publish.dksh --dest web:/srv/site` (already takes `HOST:DIR`). The ssh key for this is its own, locked in `authorized_keys` to a forced command (`rrsync`, rsync's restricted mode, if our `rsync` package ships it; else a small wrapper), so a stolen build-server key cannot get a shell on the web server.
4. Move `/mnt/dkbuild/web-archive` (`dkrescue.iso`) over too.
5. Switch the router's 80 and 443 from beavercreek to the web server; the DNS records do not change (same public address). Watch the Caddy access log fill; then stop `dkbuild-caddy` on beavercreek.

**G. Origimagic (mail and chat):** install from `images/server.toml`; add `mox` (or the postfix stack) and `prosody`. Reservation; forward the mail and XMPP ports to it. Before the first real mail: the reverse DNS, SPF, DKIM, DMARC; send to a mail-tester address and read the score.
XMPP: set `VirtualHost`, certificates, `mod_http_file_share` or similar, and `coturn` only if you want calls. **Add fail2ban jails for the new logs** (none exist).

**H. Cut-over and clean-up:** remove the router forward for TCP 22; test every public port from outside (a phone); confirm `fail2ban` is banning probes on the web server; take beavercreek's Caddy and its public role out of `docs/handoff.md`; update `docs/build-server.md`.

## Data, where it lives and how it is backed up

| What | Where it lives | Backup |
|---|---|---|
| the build tree: `cache/` 162 GB (sources), `work/` 411 GB (scratch, can be rebuilt), `out/` 101 GB, `repo/` 15 GB, `rootfs/`, `logs/` | build server, `/srv/dkbuild` | `repo/`, `keys/`, `cache/` and `docs/` matter; `work/` does not |
| the signing key (`keys/`) | build server and an **offline encrypted** copy | the offline copy, tested once |
| the site and the repository (copies) | web server | rebuilt from the build server by the publish step |
| mail and chat data | Origimagic | **a nightly encrypted copy to a second place** (`restic` or `borgbackup`, both packaged: borg built, restic recipe) |
| the machines' own configuration | each machine's `/etc` | a copy kept in the dkbuild tree is not enough: `restic` the `/etc` of each server too |

## Checks at every step

- `fail2ban-client status`, `ausearch -m avc -ts recent`, `dinitctl list`, `df -h` and `smartctl -a` on each server, the first week once a day.
- From outside the house: only 80, 443, the mail and XMPP ports and UDP 51820 answer; **22 does not**.
- `ssh -J` through the VPN works from the laptop and the phone's mobile data.
- Time: all servers run `chrony`; mail and signatures care.

## Decisions (answered 2026-12-15)

1. **Web server:** the test machine at 192.168.1.157 ("yes, eventually": after the build server is running).
2. **Mail domain:** `fenriros.dev`.
3. **Mail software:** not decided. Tony (the friend and future boss) runs mailcow with a third-party spam filter. mailcow is Docker only, which this project does not force on anyone, so the native choices
   stay: `mox` (one program) or postfix+dovecot+rspamd. A third-party filter works with either: the MX record points at the filter service, which cleans the mail and passes it on to the server (the server then
   accepts port 25 only from the filter's addresses). Decide after the first tests; the DNS and router plan above does not change.
4. **ISP:** they said (by email, when the internet was bought) that a self-hosted mail server is possible. Still to confirm in writing: inbound and outbound port 25 open, and that they set the reverse DNS (PTR) of 162.246.113.4 to `mail.fenriros.dev`.
5. **XMPP:** a chat server for you and Matt, as a replacement for Discord that no service can lock you out of. `prosody` is the recipe in the tree (not built yet); `coturn` (built) is for voice and video calls.
6. **Backups:** no solution yet and no money for one; long-term planning. What costs almost nothing, in this order: the repository and `keys/` copy on a spare USB disk that is unplugged between runs (`restic` or `borgbackup` to it);
   an encrypted copy of the mail and chat data on Matt's machine and yours on his (the same idea both ways, over the VPN or ssh); the signing key's offline encrypted copy, tested once. **Mail and chat data need
   a copy before anyone relies on them.** Until then, treat them as unbacked.

## Not checked

Every step above is unrun: no server image has been built, no machine has booted one, and the setup script, the dinit services, fail2ban's jails (except the Caddy filters against real logs), auditd and its rules,
WireGuard, mail and XMPP have never run on a FenrirOS machine. The times and sizes are from the development PC (2026-12-09 and 2026-12-15).
