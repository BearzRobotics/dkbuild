# Chat server: Prosody (XMPP)

`prosody` is a small XMPP (Jabber) server written in Lua. XMPP is an open chat protocol: you and your friends use any XMPP program (Gajim, Conversations, Dino, Monal, Profanity) and no company
can lock you out. FenrirOS does not install or enable it: there is no configuration, no virtual host and no account until you make them.

**Status (2026-12-28).** Prosody 13.0.8 was tried on a test machine: `prosodyctl check config` passes with the example configuration below, and the server starts and answers an XMPP
client on port 5222. A server reachable from the internet (DNS, certificates, accounts, other servers) has not been set up from this page yet; the steps for that come from the package's notes and
Prosody's documentation, <https://prosody.im/doc/>. If something does not work, run `sudo dkreport` and send it with what you typed.

## Before you start

- **A domain** and a host name for the chat server (for example `chat.example.org`) with an `A` record to the server.
- **SRV records** so that other servers and programs find it when your addresses are `you@example.org` and the server is `chat.example.org`:
  `_xmpp-client._tcp.example.org` to `chat.example.org` port 5222, and `_xmpp-server._tcp.example.org` to `chat.example.org` port 5269.
- **A certificate** for the names. Let's Encrypt works (`certbot` and `lego` are packaged), as does your own authority for a private server.
- **Ports** 5222 (programs) and 5269 (other servers) reach the machine. A server only for friends on the same network needs neither from outside.

## Setup

```sh
sudo apk add prosody
```

The configuration is not installed in `/etc` on purpose: the upstream example enables a host called `localhost`. Copy it and edit your copy:

```sh
sudo cp /usr/share/prosody/prosody.cfg.lua.dist /etc/prosody/prosody.cfg.lua
sudo chgrp prosody /etc/prosody/prosody.cfg.lua
sudo chmod 640 /etc/prosody/prosody.cfg.lua
sudo $EDITOR /etc/prosody/prosody.cfg.lua
```

Keep the `.lua` ending: Prosody picks the configuration's format from the file name, and `prosodyctl --config FILE.dist` fails with "No parser for dist".

The example ends with a `VirtualHost "localhost"` section. Every option below a `VirtualHost` line belongs to that host, so global options (ports, `log`, `admins`, `pidfile`) go above the first
`VirtualHost`; `prosodyctl check config` names the ones in the wrong place ("options set under localhost that should be in the global section").

In the file, set at least:

- `admins = { "you@example.org" }`
- a `VirtualHost "example.org"` section (and remove or leave out `localhost`)
- `c2s_require_encryption = true` and `s2s_require_encryption = true`
- `allow_registration = false`, so that nobody can make an account on your server; you add the accounts yourself (below)
- add `"*console"` to `log` if you want the messages in `/var/log/prosody.log` (the service log) instead of files in `/var/lib/prosody`

Certificates go in `/etc/prosody/certs`, readable by the `prosody` group. From a Let's Encrypt setup, `sudo prosodyctl --root cert import /etc/letsencrypt/live` copies them in.

Then:

```sh
sudo prosodyctl check                       # tells you about missing DNS records and certificates
sudo prosodyctl adduser you@example.org     # asks for the password
sudo firewall-cmd --permanent --add-port=5222/tcp --add-port=5269/tcp && sudo firewall-cmd --reload
sudo dinitctl enable prosody
```

The service runs `prosody -F` (in the foreground) as the user `prosody`. Leave `daemonize` out of the configuration: the service needs Prosody in the foreground, and Prosody 13 calls the
option deprecated in favour of `-F` and `-D`. It keeps its data in `/var/lib/prosody`. Log in from a client with `you@example.org`.

## Afterwards

- **Files, group chats, mobile push:** Prosody has modules for them (`mod_http_file_share`, `muc`, `mod_cloud_notify`). The community ones are listed at <https://modules.prosody.im/>; put them under
  `plugin_paths`. Compare your result with the "compliance" checks in `prosodyctl check` and with the XMPP Compliance Tester (<https://compliance.conversations.im/>).
- **Voice and video calls** need a TURN server: `coturn` is packaged. It is not needed for text.
- **Back up** `/var/lib/prosody` (accounts and, with file sharing, the uploads) and `/etc/prosody/prosody.cfg.lua`, encrypted, to a second machine.
- **Intrusion bans** for the Prosody log are not set up for you.
