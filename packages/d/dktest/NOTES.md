# dktest

Tests the FenrirOS packages installed on a system (docs/dktest.md). A dksh script (files/dktest.dksh), written 2026-12-26
(the user: a test suite for the common software of the repository, written in dksh, that only tests what a system has;
tests kept with the recipes, in TOML). Two kinds of check: generic ones made from each installed package's file list
(libraries that load, script interpreters that exist, links that lead somewhere, pkg-config files that resolve), and the
tests of each recipe's test.toml (packages/<letter>/<name>/test.toml, SPEC.md 5.10), which the option `recipetests` lays
in at /dkbuild/tests: they are not part of the packages they test, so adding or changing a test rebuilds dktest and
nothing else. Profiles (files/profiles) select packages by meta package and by name. Needs dksh 0.16.0-alpha.9
(sys.requires). Written with files only, no source.

## History (newest first)

- 1 r4 (2027-01-01): the recipe tests it carries changed (fontconfig skips on a system without fonts, llvm's clang tests
  need musl-devel and llvm-libcxx-devel, zstd's needs diffutils: found by `dkbuild image --test` on the mail server
  image). No change to dktest itself. Not built.
- 1 r3 (2026-12-30, the user: checks for what the 2026-12 world's fixes found): three generic checks. **modules**: each
  package's main Perl modules (vendor_perl) and Python modules (site-packages; the nearest to each top-level name) load in
  a private directory; a module, or a library a binding opens by name, that is not there fails (perl-xml-parser 2.61
  without File::ShareDir; lilv's binding opening liblilv-0.so, which only lilv-devel has), anything else that stops the
  load is a warning; a package built for another python3 fails as such (python-uharfbuzz under python3.14). PyGObject's
  gi/overrides are left out (gi loads them). **script targets**: absolute paths in /usr, /opt, /bin, /sbin and /lib on a
  shell script's exec lines are there (apache-tika's wrapper named the 4.2.0 jar). **headers**, only with --headers, which
  warns first that it is a heavy load: each installed C/C++ header compiles on its own with its package's pkg-config
  cflags (botan's installed headers needed <algorithm> under libc++ 23); problems are warnings, always shown. The whole
  build server (1393 packages, generic checks, 12 minutes) gave 2 failures and 2 warnings from the new checks:
  python-uharfbuzz (python3.14), setools (setoolsgui needs PyQt6), lilv (as a warning then; now a failure) and
  libblockdev's gi override (now left out). flex's test.toml has a 5000-character %array token (flex r1 fails it with
  "token too large, exceeds 1024", r2 passes). Not built.
- 1 r2 (2026-12-28, the rotation through the repository): a link into /etc that leads nowhere is a warning ("not there
  until the package is configured"), not a failure: a server package ships inert and may point at the configuration its
  setup step writes (bookstack's /usr/share/bookstack/.env -> /etc/bookstack/env). Not built.
- 1 r2 (2026-12-28): every apk call has --no-network. The first run on the test machine printed "WARNING: updating and
  opening https://repo.fenriros.dev/...: Connection refused" once per apk call: apk refreshes the indexes first, and
  dktest is meant to use no network. Not built.
