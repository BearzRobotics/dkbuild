# botan

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/botan/template.py cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

- 2026-12-25: 3.11.1 -> 3.14.1 (upstream minor release; the pre-rebuild update
  batch).
- 2026-12-30: setup stopped silently at its checks: in 3.14 `secmem.h` and
  `buffer_stuffer.h` no longer use std::copy and the like, so the include
  workaround (still needed, it adds `<algorithm>`/`<exception>` to about 110
  files) left them alone and `grep -q '^#include <algorithm>'` on them failed.
  The fixed-file checks are replaced by one that holds for any version: after
  each `add`, no file that uses those functions lacks the header. Not built.
