# libsearpc

libsearpc: simple C RPC framework over JSON (from Seafile); dosemu2 builds its optional
`searpc` plugin against it. Autotools, needs glib and json-glib.
UNVERIFIED: the v3.3-latest tag (a moving tag upstream) is pinned by hash.
r2: builddeps jansson (configure: "Package requirements (jansson >= 2.2.1) were not met").

## History (newest first)

- 3.3_git r4 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`)
  name python3 after install, followed by a check that none is left. FenrirOS installs python3 only; dktest on the test
  machine found /usr/bin/searpc-codegen.py. Not built.
