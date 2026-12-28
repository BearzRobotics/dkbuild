# cockpit

Cockpit: a web interface for servers (shell, terminal, files, accounts, network, storage).
Release tarball (autotools; the JavaScript bundles in dist/ are already built). Survey and
limits: wip/queue/COCKPIT-NOTES.md. WRITTEN, NOT BUILT: expect fixes at configure time.
- libsystemd: elogind ships libsystemd.pc (sd-bus, sd-login, sd-daemon), so configure finds it;
  --with-systemdunitdir keeps configure away from systemd.pc and the unit files it installs
  are removed again (nothing here runs them).
- krb5: MIT Kerberos (krb5.pc / krb5-gssapi.pc), what src/session/session.c expects (gss_store_cred_into, gss_acquire_cred_from; 2026-12-16: moved from Heimdal, whose
  missing MIT-only APIs it failed against).
- No systemd: the Services, Logs and Timers pages cannot work (systemd D-Bus, journald).
- cockpit-ws runs as a dinit service on 127.0.0.1:9090 without TLS (cockpit-tls and the
  per-connection instances are systemd socket units, not used). Reach it through an SSH
  tunnel or a TLS reverse proxy (cockpit-ws --for-tls-proxy); see README.FenrirOS.
Installed inert (docs/requests.md): the service is shipped, not enabled; logins are the
system's own accounts through PAM (the `cockpit` stack), no default credentials.
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).

## History (newest first)

- 375 r1 (2026-12-28): the branding of other distributions (links to their logo packages) and default's two Anaconda links
  are removed after install, with a check that no link in branding/ leads nowhere; dktest on the test machine found about
  40 of them. Not built.
- 2026-12-25: 372 -> 375 (upstream patch release; the pre-rebuild update batch). Not built.
