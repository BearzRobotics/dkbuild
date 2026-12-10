# What the build does for security

## Compiler and linker flags

Every package built with clang or GCC gets `-fstack-protector-strong` (stack canaries) and `-Wl,-z,relro,-z,now` (full RELRO: the table of imported
functions is read-only and bound at start-up). A recipe can turn them off with `options = ["!hardening"]`; only `valgrind` does. The flags were decided on
2026-11-29 and are set in `src/profile.zig` of the dkbuild repository. Not set: forced position-independent executables (PIE; most programs get it from the
toolchain's default), `-fstack-clash-protection`, `-fcf-protection`, zero-initialised locals. `_FORTIFY_SOURCE` does not apply: musl has no fortify support.
The kernel has its own hardening options (for example `INIT_ON_ALLOC_DEFAULT_ON`).

## What an audit found (2026-12-09)

All 16,115 programs and libraries in the newest build of each of the 5,151 packages in the repository were read with `readelf`:

| Check | Result |
|---|---|
| Dynamic executables that are PIE | 4,556 of 4,835 (94%) |
| Full RELRO | 15,166 of 15,651 dynamic files (96%) |
| `BIND_NOW` | 14,768 (94%) |
| Stack protector referenced | 12,896 (82%; small files can have none) |
| Executable stack | 2 files, both in `grub-i386-pc` |

Packages without RELRO: Go programs (`caddy`, `gh`, `esbuild`, `grafana`, `amass`, `cni-plugins`), the Dart tools, `guile`, `aisleriot`: Go and Dart link
by their own toolchains, which our flags do not reach. Not PIE: the GCC toolchains and cross toolchains, `ghc`, `fpc`, `incus`, and the Zig programs
`dkde` and `util-terminal` (Zig builds position-dependent programs unless asked). 64 packages have no `BIND_NOW` at all, among them `perl`, `lua`, `dnsmasq`,
`haproxy`, `zip`, `unzip`, `exim` and `forgejo`: they set their own flags or predate the defaults.

Whether to add PIE and `-fstack-clash-protection` to the defaults is open: any change rebuilds everything, so it belongs to the full rebuild.

## Not hardened by the build

Services and desktop logins are not confined by SELinux yet (selinux.md). Programs you build yourself get no flags from us.
