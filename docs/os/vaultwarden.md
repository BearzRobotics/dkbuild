# Password vault: Vaultwarden

`vaultwarden` is a small server that speaks the Bitwarden protocol, so the Bitwarden apps and browser extensions (and the command line client `rbw`) work with it. It stores every password you
give it, encrypted with your master password, on your own machine. The official Bitwarden server needs Docker and SQL Server, and FenrirOS does not force either on anyone; Vaultwarden does not need them.
FenrirOS does not install or enable it.

**Status (2026-12-17).** The package is written (Vaultwarden 1.37.5 with the web vault 2026.10.1), but this page has not been followed on a real machine yet. If something does not work, run
`sudo dkreport` and send it with what you typed.

## Where to run it

The vault holds the keys to everything else, so give it **a machine of its own** if you can (any old PC uses about 50 MB of memory), reached only from your house and over a VPN such as WireGuard
(`wireguard-tools` is packaged). Do not forward a port to it from the internet, and do not share it with a public web server: the public one is the machine that gets attacked.

## Setup

```sh
sudo apk add vaultwarden caddy sqlite3
```

Bitwarden's apps refuse plain HTTP, so the vault needs HTTPS. The simple way is to let Vaultwarden listen on the machine itself and put Caddy in front of it.

1. Edit `/etc/vaultwarden.env` (a copy of the upstream template, with the web vault and data folders already set at its end). Set these lines, removing the `#` where needed:

   ```
   DOMAIN=https://vault.example.org
   ROCKET_ADDRESS=127.0.0.1
   ROCKET_PORT=8000
   SIGNUPS_ALLOWED=true
   ```

   Vaultwarden would otherwise listen on every address, and sign-ups are open by default; the third step closes them again. **Leave `ADMIN_TOKEN` out:** without it the admin page is off, which is the safe state.
2. Give Caddy a `/etc/caddy/Caddyfile`:

   ```
   vault.example.org {
       reverse_proxy 127.0.0.1:8000
   }
   ```

   With a name in public DNS, Caddy gets a Let's Encrypt certificate by itself. For a name that only exists inside your house, use `tls internal` in the block: Caddy then makes its own certificate
   authority, and **each device must trust that root once** (`root.crt`, in Caddy's data folder under `pki/authorities/local/`) before the Bitwarden apps accept it.
3. Start both, and let only the networks you trust reach port 443 (the server ISO uses `firewalld`; replace the address range with yours):

   ```sh
   sudo dinitctl enable vaultwarden caddy
   sudo firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.1.0/24" service name="https" accept'
   sudo firewall-cmd --reload
   ```
4. Open `https://vault.example.org` and create **your** account. Then close the door: set `SIGNUPS_ALLOWED=false` in `/etc/vaultwarden.env` and run `sudo dinitctl restart vaultwarden`. More people
   can be added later by turning it on again for a moment.
5. In each Bitwarden app: log in, choose "self-hosted", and enter the server address. Turn on two-step login (an authenticator app) for your account; Vaultwarden supports it for free.

## Backups: the one thing you cannot lose

All data is in `/var/lib/vaultwarden` (the database `db.sqlite3`, the keys and the attachments). Copy it while the database is not mid-write, with SQLite's own copy:

```sh
sudo -u _vaultwarden sqlite3 /var/lib/vaultwarden/db.sqlite3 ".backup '/var/lib/vaultwarden/db-backup.sqlite3'"
```

Then copy that file, `rsa_key*`, and `attachments/` and `sends/` if you use them, to a **second machine or a USB stick**; a backup on the same disk does not survive that disk. Also keep one *encrypted export*
from the Bitwarden app (Tools, Export vault, encrypted) somewhere else. The archive holds the vault's encrypted data; it is still protected by your master password.

## Rules that keep it small

- No port forward on the router for it, and no public DNS name unless you accept that anyone can reach the login page.
- Updates: `apk upgrade`, after a backup. The web vault comes with the package; do not replace it by hand, because the apps and the server drift apart over a year.
- Passwords you forget cannot be recovered: there is no reset. Keep the master password and one recovery path somewhere safe.
