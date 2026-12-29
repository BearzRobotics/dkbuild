# gnupg

First imported from Chimera Linux cports (main/gnupg; cports is BSD-2-Clause, Copyright (c) Chimera Linux
contributors).

`patches/pcsc.patch` (from Chimera): scdaemon's default PC/SC driver is `libpcsclite.so.1` on every libc, not only on
glibc; upstream's fallback name `libpcsclite.so` exists only with pcsc-lite's -devel package installed. `setup` checks
that the unversioned name is gone.

The freepg patch series (gitlab.com/freepg/gnupg: the distribution patches Debian, Fedora and Arch share, such as
not offering OCB/AEAD key preferences, SHA-512 and AES-256 defaults, importing keys without a user ID) was downloaded by
the recipe up to 2.4.9 but never applied: FenrirOS's gnupg has always been upstream's. Whether to apply it is the
maintainer's decision; freepg's 2.5 series reached 2.5.21 by 2026-12-28.

## History (newest first)

- 2.5.25 r1 (2026-12-28): 2.4.9 -> 2.5.25. GnuPG 2.4 reached its end of life on 2026-06-30 (gnupg.org's download
  page); 2.5 is the current stable series. Its requirements are met by the tree (libgpg-error 1.56, libgcrypt 1.12,
  libassuan 3, libksba 1.8, npth 1.2). pcsc.patch applies unchanged. The unused freepg source is gone. Not built.
- 2.4.9 r5 and before: held at 2.4 in the majors of 2026-12-25 (freepg's patches only reached 2.5.21).
