# The password vault (Vaultwarden) on its own machine

Decided 2026-12-15 (the user): the password manager is Bitwarden, served by **Vaultwarden** (a small Rust server that speaks Bitwarden's protocol; every official Bitwarden app and `rbw` work with it), and it
lives on **its own machine**, not next to the web server. The official Bitwarden server is .NET with SQL Server and expects docker, which the project does not force on anyone.

## Why its own machine, and which

The web server is the one machine that faces the internet (80/443, scanned every few minutes: `docs/build-server.md`, "Attacks and logs"). The vault holds every other password, so it should share nothing with it:
no common disk, no common accounts, and **no port on the router**. Reached only from the house and over the WireGuard tunnel (`docs/wireguard.md`).

| Machine | Fit |
|---|---|
| web server (G3S, public) | no: public, and it is the thing being attacked |
| mail/XMPP (Origimagic, public ports 25/465/993/5222) | no: same reason |
| build server (closet, VPN only, no public ports) | **good for now**: private by design. It runs the builds, so keep the vault's backups off it too |
| a small machine of its own (any old PC, a Raspberry-class board; Vaultwarden needs about 50 MB of memory) | **the goal**: nothing else to compromise it. Moving later is the data folder plus `vaultwarden.env` |

## Setup (one script, a plan first)

On the vault machine, with `vaultwarden` and `caddy` installed (apk add vaultwarden caddy sqlite3 firewalld):

```
sudo contrib/vaultwarden-setup.dksh init --domain vault.fenriros.dev              # a plan: nothing changes
sudo contrib/vaultwarden-setup.dksh --apply init --domain vault.fenriros.dev --enable
dinitctl start vaultwarden caddy
sudo contrib/vaultwarden-setup.dksh --apply signups on                           # create YOUR account in the browser, then:
sudo contrib/vaultwarden-setup.dksh --apply signups off
```

What `init` does: the service listens on 127.0.0.1 only; Caddy answers HTTPS for the name (Bitwarden's apps refuse plain HTTP) with a certificate from Caddy's own private authority; sign-ups and invitations
off; **no admin token, so the admin page is off**; password hints off; firewalld lets 443/tcp in only from `192.168.1.0/24` and the tunnel `10.44.0.0/24` (`--allow` changes that). It never touches a Caddyfile it did not
write, and runs again without changing anything already done. `status` shows the settings, the services and the newest backup.

## The name and the certificate

- **No public DNS record, no router forward.** `vault.fenriros.dev` exists only in the home DNS (the split DNS of `docs/migration.md`: a host override on the router, or Unbound) pointing at the vault machine's
  LAN address. From away, connect the WireGuard tunnel first; its DNS (`DNS = 10.44.0.1`) must give the same answer.
- Let's Encrypt cannot certify a name that nothing public answers for, so Caddy makes its own authority (`tls internal`). **Each device trusts its root certificate once**: copy `root.crt` from Caddy's data folder
  (`find / -path '*pki/authorities/local/root.crt'` on the vault machine, usually under Caddy's home) to the device and install it as a trusted certificate authority (Linux: the browser's own certificate
  settings or the system store; Android: Settings, security, install a certificate, CA; iPhone: install the profile, then switch it on under Settings, General, About, Certificate Trust Settings).
  If you later move the DNS provider to one with an API, Caddy can get a real certificate by the DNS challenge and the step goes away.
- In each Bitwarden app: log in, "self-hosted", server URL `https://vault.fenriros.dev`.

## Backups (the one thing you cannot lose)

`sudo contrib/vaultwarden-setup.dksh --apply backup` writes `/var/backups/vaultwarden/vaultwarden-DATE.tar.gz` (mode 0600; the database is copied by sqlite itself, so it is never torn; keys and attachments
included; newest 14 kept). A cron line is not installed for you (nothing ships active); to run it nightly: `30 3 * * * /path/to/contrib/vaultwarden-setup.dksh --apply backup`.
A backup on the same machine does not survive that machine. Until the real backup plan exists, **at least**: copy the newest file to a USB stick weekly, and keep one **encrypted export** from the Bitwarden
app (Tools, Export vault, encrypted) somewhere else. The archive holds the vault's encrypted data and the server's keys; the vault itself is still protected by your master password.

## Rules that keep it small

- Never forward 443 on the router to this machine; never list it in public DNS.
- Admin page stays off (no `ADMIN_TOKEN`); if one is ever needed, set it for one session and remove it.
- Updates: `apk upgrade` as for the rest; take a backup first. Bitwarden's clients and the server version drift apart over a year, so update the web-vault with the package, not by hand.
- Turn on two-step login in the Bitwarden app (an authenticator app; Vaultwarden supports it without a licence).

## Not done / untested

The script is tested against fake `firewall-cmd`, `dinitctl` and a real sqlite3 database; nothing here has run on a real machine. The `vaultwarden` package is built from this tree's recipe (1.37.5) but has not been installed
or started anywhere yet; its dinit file runs it as `_vaultwarden` with `/etc/vaultwarden.env`. `caddy` 2.11.9 is built (the recipe began as an import from another distribution); `vaultwarden` was not in the repository on 2026-12-15 and was queued in the world run.
