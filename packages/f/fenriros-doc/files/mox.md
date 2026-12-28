# Mail server: mox

`mox` is a complete mail server in one program: SMTP in and out, IMAP, a webmail, an admin page, SPF, DKIM, DMARC, MTA-STS, a junk filter and its own certificates (ACME). It needs no Docker and
no other mail software. FenrirOS does not install or enable it: nothing runs until you do the steps below.

**Status (2026-12-28).** mox 0.0.17 is packaged and the program runs on a test machine (`mox version`, `mox example`), but this page's setup has not been followed on a
real mail server yet. The commands come from the package's own notes and from mox's documentation, <https://www.xmox.nl/>. If something does not work, run `sudo dkreport` and send it with what you
typed.

## Before you start

A mail server for the whole internet is mostly not about the software. Check these first, or mail will not arrive or will land in spam:

- **A domain** you control, and a host name for the server (for example `mail.example.org`) with an `A` record to the server's public address.
- **Port 25.** Many home internet providers block it in one or both directions. Ask yours, and test from outside the house, before anything else.
- **Reverse DNS (PTR).** The public address must answer with the server's host name. Only the owner of the address (your provider) can set it. Many mail servers refuse mail without it.
- **The ports reach the machine:** 25 (mail in), 465 or 587 (your mail programs sending), 993 (IMAP), and 80 and 443 if mox gets its own certificates. If a web server such as Caddy already owns 80 and 443, see the note at step 1.
- **A correct clock.** Install `chrony` (the server ISO already has it): signatures and certificates depend on it.

## Setup

```sh
sudo apk add mox
```

The program is `/usr/bin/mox`, its working folder is `/var/lib/mox` (the configuration and the mail go below it), and it runs as the system user `_mox`.

1. As root, in `/var/lib/mox`, make the configuration, the first account, its password and the DKIM keys, naming the user mox should run as:

   ```sh
   cd /var/lib/mox
   sudo mox quickstart you@example.org _mox
   ```

   Add `-existing-webserver` if another web server already has ports 80 and 443; mox then does not bind them, and you proxy its web pages from that server. Read the file `quickstart.log`: it
   lists every DNS record to create (MX, SPF, DKIM, DMARC, the reports addresses, and DANE and MTA-STS if you want them). Create them at your DNS provider.
2. Check the result:

   ```sh
   sudo mox -config /var/lib/mox/config/mox.conf config test
   ```
3. Open the ports in the firewall (the server ISO uses `firewalld`):

   ```sh
   sudo firewall-cmd --permanent --add-service=smtp --add-service=smtps --add-service=imaps
   sudo firewall-cmd --permanent --add-service=http --add-service=https
   sudo firewall-cmd --reload
   ```
4. Start it, and have it start at boot:

   ```sh
   sudo dinitctl enable mox
   ```

   The service runs `mox -config /var/lib/mox/config/mox.conf serve`. The file `mox.service` that quickstart writes is for systemd: ignore it.
5. The admin page is at `/admin/` on the server (the admin password is the one quickstart printed), and the webmail at `/webmail/`. Add your account to a mail program with IMAP on port 993 and
   SMTP submission on 465 or 587.

## Afterwards

- **Send a test message** to an address at another provider, and read the headers of what arrives: SPF, DKIM and DMARC should all say *pass*. mox's admin page also shows what it found.
- **Start DMARC gently:** `p=none` first, then `quarantine` once the reports look right.
- **Back up** `/var/lib/mox` (the mail and the configuration, with the DKIM keys). A mail server's backup is the one thing you cannot make afterwards; copy it to a second machine, encrypted
  (`restic` and `borgbackup` are packaged).
- **Updates:** `apk upgrade` as for the rest. Take a backup first; mox upgrades its data files on start.
- **Intrusion bans** for the mail logs are not set up for you (`fail2ban` ships with sshd and recidive jails only).

## Mailcow, if you want it

[Mailcow](https://mailcow.email/) is another good mail server, and it is Docker only. FenrirOS does not forbid it: install Docker as the [containers page](containers.md) describes and follow Mailcow's own
documentation. Do not run it on the same machine as mox: they want the same ports.
