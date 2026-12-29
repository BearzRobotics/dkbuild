# coreutils

GNU core utilities. Follows the DKRescue post's build of coreutils 9.6.

## How it is built

- **Static** (since r2, 2026-11-29, the user: the foundational repair tools are static where it makes sense): the
  programs are linked statically, and the install step refuses a program with a loader. stdbuf's preload library
  has to stay shared, so it is built first with the usual flags, and the programs after it with -static (-shared with
  -static gives a library that crashes). The libraries it links are declared (r3: they came from the build image,
  which has no static libcrypto). configure names the shared libgmp by its path, which a static link refuses, so it is
  linked by name (r4).
- **env stays dynamic** (r5). Programs read the loader path in /usr/bin/env to learn which C library the system
  uses: Zig took a static one to mean glibc, and native builds failed (zig-0.17.1 in the rebuild). busybox env covers
  a broken C library.
- **chroot** is an admin command: it goes to /usr/sbin and its manual to section 8.
- **Translations** (`gt_cv_func_gnugettext3_libc=yes`, r2 of 9.13, 2026-12-27). coreutils' configure carries gettext
  0.18.2's check (m4/gettext.m4, serial 66), which links against glibc's internal `_nl_msg_cat_cntr` and
  `_nl_domain_bindings`. musl has neither, so it said "GNU gettext in libc... no" and coreutils was built without
  translations, without a word. gettext 0.24's check (serial 81) skips those symbols when libintl.h defines
  `__GNU_GETTEXT_SUPPORTED_REVISION`, which musl's does; the cache variable gives configure that answer (3: coreutils
  asks for `need-formatstring-macros`). musl's gettext is in libc, so the static programs need nothing more. The
  install step checks the catalogs are there. The same fix went into shadow and grep.

## History

Newest first.

- 9.13 r3 (2026-12-28, the user): built with SELinux. Without it `ls -Z` and `stat -c %C` printed `?` or "Not
  supported" on a system whose files are labelled (found on the build server, enforcing), and `id -Z`, `mkdir -Z` and
  `cp --preserve=context` could not work. The programs stay static: libselinux, libsepol and pcre2 link in as static
  libraries (pcre2 moves with the policy's compiled file contexts anyway). Tried in scratch with the repository's
  static libraries: `ls -Z`, `stat -c %C`, `id -Z` and `cp --preserve=context` showed the policy's labels. On a system
  without SELinux nothing changes. Not built.
- r2 (2026-12-27, the user: fix coreutils and grep too): translations, see above. The notes moved out of
  package.toml into this file.
- 2026-12-25: 9.12 -> 9.13 (upstream minor release; the pre-rebuild update batch).
- r5: env stays dynamic.
- r4: libgmp linked by name in the static link.
- r3 (2026-11-29): the libraries it links are declared.
- r2 (2026-11-29): the programs are linked statically; static libraries too (in coreutils-static).
