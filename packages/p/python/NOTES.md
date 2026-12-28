# python

Follows the DKRescue post's build of python 3.14.3; the importer's draft of
Chimera's recipe was not used.
util-linux-bootstrap: libuuid from the starting root (python -> util-linux -> eudev -> kmod -> ... -> python).
util-linux-devel, zstd-devel declared: the old build image had what the build uses; without it the feature was left out
silently (2026-11-30, comparing the rebuild's packages with the old ones).
2026-12-17: 3.14.10 -> 3.15.3 (final release; sha256 equals the one in python.org's Python-3.15.3.tar.xz.spdx.json).
Everything in the tree that names the version was checked: audiotube (now asks pkg-config), libsigrokdecode (python-3.15-embed).
The system libraries it finds are unchanged (expat 2.11.0, openssl 3.5, sqlite 3.54, libffi, zstd).

## History (newest first)

- 3.15.3 r5 (2026-12-28): /usr/bin/python is a link to python3 (the maintainer's decision): the test machine's dktest
  rotation found about ten packages with scripts that start `#!/usr/bin/env python` (each fixed in its recipe meanwhile;
  those fixes stay). Every package built with python in its build root rebuilds after this, which was accepted. Not
  built.
