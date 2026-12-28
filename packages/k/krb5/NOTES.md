# krb5

MIT Kerberos 5 (krb5), the Kerberos of this system. 2026-12-16, the user: "switch the tree to MIT" (it was Heimdal, imported with Chimera's recipes and
never a decision: docs/requests.md question 1). MIT is what most software is written against (curl, cockpit, SSSD, dotnet, nfs-utils, Samba as a member
server ...), which is why. It installs libkrb5, libgssapi_krb5, libkadm5*, krb5-config, kinit/klist/kdestroy/kpasswd/ksu, and the server programs
(krb5kdc, kadmind, kdb5_util, kadmin.local, kprop).
Not built yet: expect first-build fixes. Heimdal's files collide with these (libkrb5, libgssapi, krb5-config, kinit ...): one or the other per system, so the
recipes that used Heimdal are moved to this package in the same change and packages/h/heimdal goes away.
Servers ship inert (AGENTS.md rule 7): the dinit services krb5kdc and kadmind are installed but not enabled, and no /etc/krb5.conf or realm database is
made; setup is the administrator's (kdb5_util create -s, then enable the services).
Choices: OpenSSL for crypto and TLS (the tree's), LDAP back end (openldap), keyutils for the kernel keyring ccache, readline for kadmin; the bundled libverto
(the tree has none; the library is built into the KDC and kadmind, not installed); libcom_err and libss: krb5's own copies are used (no --with-system-et or
--with-system-ss: e2fsprogs ships its own, and the two would collide in /usr/lib). Static libraries too (AGENTS.md rule 4), from a second build (see below).
1.22.4 is the newest release at kerberos.org (the 1.22 series, 2026).
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).

## History (newest first)

- 1.22.5 r2 (2026-12-28): compile_et's manual page goes with the program (r2 left both to e2fsprogs): krb5-doc's
  /usr/share/man/man1/compile_et.1 was e2fsprogs-doc's file too, and apk would not install both (test machine). Not
  built.
