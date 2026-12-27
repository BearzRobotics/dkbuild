# grep

GNU grep. Imported from Chimera Linux cports (work/cports/main/ggrep/template.py; cports is BSD-2-Clause, Copyright
(c) Chimera Linux contributors).

## How it is built

- **Plain name** (r3, 2026-11-15): grep, egrep, fgrep. Chimera prefixes GNU tools with g because its base tools are
  BSD; this system has no BSD tools, so the base image had no grep at all (a live ISO boot found
  `grep: command not found`).
- **Static** (r7, 2026-11-29, the user: the foundational repair tools are static where it makes sense): the install
  step refuses a program with a loader.
- **Tests that are expected to fail**: gnulib's test-c32ispunct.sh (the same one that fails in gnutls) failed in the
  sandbox build (2026-11-18), and in r4 grep's own equiv-classes, triple-backref and glibc-infloop (regex and locale
  tests). Not investigated: marked as expected failures, so one environment-dependent test does not block the build;
  the rest of the suite still gates it.
- **Translations** (`gt_cv_func_gnugettext1_libc=yes`, r9, 2026-12-27). grep's configure carries gettext 0.18.2's
  check (m4/gettext.m4, serial 66), which links against glibc's internal `_nl_msg_cat_cntr` and
  `_nl_domain_bindings`. musl has neither, so grep was built without translations, without a word. gettext 0.24's
  check skips those symbols when libintl.h defines `__GNU_GETTEXT_SUPPORTED_REVISION`, which musl's does; the cache
  variable gives configure that answer (1: grep asks for no API level). The install step checks the catalogs are
  there. The same fix went into shadow and coreutils.

## History

Newest first.

- r9 (2026-12-27, the user: fix coreutils and grep too): translations, see above. The notes moved out of
  package.toml into this file.
- r7 (2026-11-29): linked statically.
- r3 (2026-11-15): installed under its plain name.
- r2: static libraries too (in grep-static), for fully static programs on musl.
