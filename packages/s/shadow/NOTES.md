# shadow

login, su, passwd, useradd and friends. util-linux is built without login and su, which come from here; its sulogin
is the system one, so shadow ships none. Imported from Chimera Linux cports (main/shadow/template.py; cports is
BSD-2-Clause, Copyright (c) Chimera Linux contributors).

## How it is built

- **PAM** (since r6, 2026-11-15: the system adopts PAM all the way; SELinux's pam_selinux and the shell lock screens
  need it). login, su, passwd and the account tools authenticate through linux-pam. The stacks are in files/pam.d,
  installed to /usr/lib/pam.d and included from linux-pam-base's system-auth and system-login. The root-only account
  tools (useradd, groupadd ...) accept root with pam_rootok and nobody else.
- **login.defs** is upstream's; Chimera's login.defs patch is still left out.
- **Patches** are Chimera's: defaults.patch (default shell /bin/sh, no mail spool), xstrdup.patch and
  usermod-move-home-errmsg.patch (two fixes).
- **No logind** (`--disable-logind`, 2026-12-27). 4.21.1 defaults to logind (`enable_logind="yes"` in configure.ac): login, the failed-login
  records and the session count go through sd_session_* instead of utmp, and configure stops when it cannot link
  `-lsystemd`. FenrirOS has no systemd, and elogind is not always installed (seatd or elogind is chosen per machine),
  so shadow keeps the utmp code it used up to 4.17.2. Nothing that worked before is lost.
- **Translations on musl** (`gt_cv_func_gnugettext2_libc=yes`, 2026-12-27). shadow's configure carries gettext
  0.18.2's check (m4/gettext.m4, serial 66), which links against glibc's internal `_nl_msg_cat_cntr` and
  `_nl_domain_bindings`. musl has neither, so it said "GNU gettext in libc... no" and built without NLS, and r12's
  install check found no shadow.mo. gettext 0.24's check (serial 81) skips those symbols when libintl.h defines
  `__GNU_GETTEXT_SUPPORTED_REVISION`, which musl's does; the cache variable gives configure that answer. tar, whose
  check is newer (serial 71), gets it by itself; coreutils and grep, with old checks too, still build without
  translations.

## History

Newest first.

- 2026-12-27: 4.21.1 failed to configure ("libsystemd not found"): `--disable-logind`, see above. The notes moved out
  of package.toml into this file.
- 2026-12-27: then failed at r12's install check (no shadow.mo): translations on musl, see above. r12 had never been
  built, so its "musl's gettext is enough" had not been tested.
- 2026-12-25: 4.17.2 -> 4.21.1 (upstream minor release; the pre-rebuild update batch).
- r12 (2026-12-25, the user: build the parts that were left out): translations. `--disable-nls` was set with no
  reason; musl's gettext is enough (106 packages here ship catalogs), and the install step checks they were made.
- r11 (2026-12-25, the user: build the SELinux support; the system runs SELinux enforcing): useradd and the other
  account tools label the files they make and take -Z (an SELinux user), with libsemanage (`--with-selinux`; it was
  built without).
- r10 (2026-12-10, the user): new accounts get dksh (in base) as their login shell; /etc/default/useradd.
- r7: default.useradd names group 999, base-files' `users` (GROUP=100 does not exist here and useradd warned).
- r6 (2026-11-15): PAM, see above.
- r4: static libraries too (in shadow-static), for fully static programs on musl.
- r3: rebuilt with the empty directories it installs (dkbuild's splitter dropped them).
- r2: no sulogin: util-linux's is the system one.
