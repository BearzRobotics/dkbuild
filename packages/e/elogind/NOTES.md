# elogind

The recipe's background and older history are still in package.toml's header comments.

## Patches

- `gshadow.patch` (rewritten for 257.16): musl has no gshadow (`<gshadow.h>`, `struct sgrp`,
  `getsgnam_r`) and no NSS. elogind 257 includes `<gshadow.h>` unconditionally (upstream issue
  elogind/elogind#362; their main branch now carries systemd's stub, `src/include/musl/gshadow.h`).
  The patch adds that stub as `src/shared/gshadow.h` (LGPL-2.1-or-later, as elogind): `struct sgrp`,
  and a `getsgnam_r` that returns EOPNOTSUPP, which the caller treats as "no shadow group", the truth
  on musl. It also compiles `user-record-nss.c` always: upstream builds it only with the NSS module,
  but `userdb.c`, linked into logind and pam_elogind, calls it. With that, `-Dnss-elogind=false` (an
  NSS module is glibc-only) links. For 255 the patch only dropped the include: that code was behind
  `ENABLE_GSHADOW` then, which 257 removed.

## History

Newest first.

- 2026-12-27: 257.16 r1 first build failed in user-record-nss.c and userdb.c (`struct sgrp`,
  `getsgnam_r`): gshadow.patch rewritten as above, `-Dnss-elogind=false`. Not built.
