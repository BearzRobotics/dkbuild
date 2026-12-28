# prosody

Prosody: a lightweight, extensible XMPP (Jabber) server in Lua 5.4. Its C
helper modules (util/*.so) are built against the system Lua and OpenSSL
(crypto), with ICU for IDNA/stringprep (upstream's default) and the
getrandom() CSPRNG. Lua libraries it needs are packaged separately:
lua5.4-socket, lua5.4-expat, lua5.4-filesystem, lua5.4-sec (TLS) and
lua5.4-zlib (stream compression). Prosody's optional ones are rundeps too (the user
wants them all installed, 2026-12-20): lua5.4-dbi with its SQLite3, PostgreSQL and
MySQL drivers (SQL storage), lua5.4-lsqlite3, lua5.4-event (libevent backend),
lua5.4-unbound (DNS through libunbound, DNSSEC and DANE), lua5.4-ldap (LDAP login)
and lua5.4-readline (prosodyctl shell); plus prosody-modules (the community
modules) and luarocks. Not packaged: luaposix (an optional extra of the
readline binding, only used when $HOME is unset).
Source edits: none to the source; after `make install` the configuration
upstream installs as /etc/prosody/prosody.cfg.lua is moved to
/usr/share/prosody/prosody.cfg.lua.dist. It defines an active
VirtualHost "localhost" and example.com, which the inert-server policy
forbids as an active site (docs/requests.md); the certs/ build files
upstream copies into /etc/prosody/certs are dropped (no example certificates
are generated: --no-example-certs).
r2 (2026-12-20, the user): the example configuration is /usr/share/prosody/prosody.cfg.lua.dist, not under /usr/share/doc: the
doc subpackage holds /usr/share/doc, so the setup steps copied a file that was not there unless prosody-doc was installed.
README.FenrirOS (in prosody-doc) now also covers registration, storage, and STUN/TURN through coturn.
r3 (2026-12-20, the user): all of Prosody's optional Lua dependencies, prosody-modules and luarocks are rundeps; README.FenrirOS covers SQL storage, the event backend, DNS, LDAP and the community modules path.
Installed inert: the dinit service is shipped, not enabled; no
/etc/prosody/prosody.cfg.lua, no hosts, no accounts. Setup: README.FenrirOS.
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).

## History (newest first)

- 13.0.9 r1 (2026-12-28): the service file's comment gives the example configuration at /usr/share/prosody (r2 moved it
  there; the comment still said /usr/share/doc/prosody). 13.0.9 is not built yet, so no release bump. Not built.
- r4 (2026-12-23, the user): the other storage back ends prosody-modules has: LMDB (lua5.4-lightningmdb,
  mod_storage_lmdb) and GDBM (lua5.4-lgdbm, mod_storage_gdbm). Left out: MongoDB (mod_storage_mongodb needs luamongo,
  which is written against the legacy mongo-cxx-driver 1.x that MongoDB itself no longer ships, and no MongoDB server
  is packaged), and the "systemd" journal bindings.
- 2026-12-25: 13.0.8 -> 13.0.9 (upstream patch release; the pre-rebuild update batch). Not built.
