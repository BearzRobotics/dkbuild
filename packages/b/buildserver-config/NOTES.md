# buildserver-config

buildserver-config (2026-12-09, the user: the old i7 machine becomes the dedicated build server and the package repository; ssh by key only, SELinux
properly set). Written, NOT built or tested. Files only, no source (as base-files is). It is for the maintainers' build server: a machine that is not
a build server does not install it.
r2 (2026-12-14): the server is PUBLIC now (Caddy on 80 and 443, certificates from Let's Encrypt, the router forwards both ports), so the private design is
gone: no nginx site on 8080, no firewalld zone `buildserver` and no `drop` default zone. Caddy's config, the dinit services of the build and the firewall
rules come from contrib/build-server-setup.dksh of the dkbuild tree (docs/build-server.md), which needs the machine's names. What it does:
 - /etc/ssh/sshd_config.d/00-buildserver.conf: public keys only, no root, wheel only (read before the installer's 10-dkinstall.conf; sshd takes the first value).
r3 (2026-12-14): depends on server-config (ssh logging, fail2ban, log retention, audit); the web jails come from the setup script.
 - /usr/sbin/buildserver-site and an hourly cron job (as dakota): zine renders fenriros-web (if checked out in /srv/dkbuild/src) and dkpkgs writes the package browser's data into the site.
 - /usr/sbin/buildserver-label and an hourly cron job: SELinux label httpd_sys_content_t on the folders Caddy serves (a file moved in keeps its old label).

## History

- r4 (2027-01-02, the user: "in the future we need to have qemu installed on this machine"): rundeps gain qemu-system-x86, edk2-ovmf and python-pexpect, which dkinstaller's QEMU install test (tests/qemu/auto_test.py) needs. The mailserver ISO's test could not run: none of the three was on the build server, and the repo's QEMU could not be installed until it was rebuilt against the new libnfs. The header moved here from package.toml. Not built.
