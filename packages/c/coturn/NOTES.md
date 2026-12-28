# coturn

coturn: TURN and STUN server (NAT traversal for WebRTC: Matrix, Jitsi, Nextcloud Talk).
Built with every database backend upstream supports: SQLite, PostgreSQL, MariaDB/MySQL, Redis (hiredis),
and the Prometheus metrics endpoint (libmicrohttpd; upstream vendors the Prometheus client).
Source edits: none. After `make install` the example configuration upstream puts in /etc/coturn
(turnserver.conf.default etc. - upstream's default has no realm, users or secrets) is kept only as
documentation under /usr/share/doc/coturn; no /etc/coturn/turnserver.conf is shipped.
Installed inert: the dinit service is shipped, not enabled; no users, no shared secret, no certificates.
Setup: README.FenrirOS.
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).

## History (newest first)

- 4.19.2 r4 (2026-12-28): the example certificate links in /usr/share/examples/turnserver/etc (cacert.pem,
  turn_server_cert.pem ... -> ../ca/...) are removed: upstream does not install examples/ca, so they led nowhere (dktest on
  the test machine). Not built.
