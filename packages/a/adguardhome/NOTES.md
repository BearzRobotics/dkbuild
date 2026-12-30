# adguardhome

AdGuard Home: a network-wide DNS server that blocks ads and trackers, with DoH/DoT/DoQ, DNS rewrites, a DHCP server
and a web interface. Go, its modules from the store (godeps); the web interface (React with webpack) is built from
source with its npm packages from the store (npmdeps) and embedded in the binary (main.go's `//go:embed build`), as
upstream does. Release channel; self-update off.

Installed inert (docs/requests.md): the dinit service is shipped, not enabled; no configuration, no account (the
setup wizard makes them; see the README about its port 3000). Setup: /usr/share/doc/adguardhome/README.FenrirOS.

## History (newest first)

- 1.0.3 r1 (2026-12-30): 1.0 has one web interface, client_v2/ (the Makefile's CLIENT_DIR; 0.107's client/ is
  gone, and setup stopped at "can't cd to client"). setup and build use client_v2; its webpack.common.js still
  writes to ../build/static, which main.go embeds, and the build's `test -d build/static` stays. Its lockfile is the
  only one in the source, so npmdeps already fetched it (1334 tarballs). The packages with install scripts are
  esbuild, unrs-resolver and fsevents, all development tools the production webpack build (babel-loader,
  postcss-loader) does not run; `npm ci --ignore-scripts` stays. Not built.
- 1.0.3 r1 (2026-12-25): 0.107.80 -> 1.0.3 (upstream major release; the user: majors before the world).
- 2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which
  is for the administrator: overrides and the boot.d links that enable a service).
