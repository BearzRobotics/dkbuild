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

- 1 r2 (2026-12-28, the rotation through the repository): a link into /etc that leads nowhere is a warning ("not there
  until the package is configured"), not a failure: a server package ships inert and may point at the configuration its
  setup step writes (bookstack's /usr/share/bookstack/.env -> /etc/bookstack/env). Not built.
- 1 r2 (2026-12-28): every apk call has --no-network. The first run on the test machine printed "WARNING: updating and
  opening https://repo.fenriros.dev/...: Connection refused" once per apk call: apk refreshes the indexes first, and
  dktest is meant to use no network. Not built.
