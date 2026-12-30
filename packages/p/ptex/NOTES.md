# ptex

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/ptex/template.py cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors. r3 (2026-12-17, the user: static libraries too, beside the shared ones): PTEX_BUILD_STATIC_LIBS on (PTEX_BUILD_SHARED_LIBS stays on): one configure builds libPtex.so and libPtex.a. The project links its tools and tests with Ptex_static when the static library is built; the sed makes that Ptex_dynamic, so they link the shared library as before. ptex.pc gets Libs.private: -lz (libPtex.a needs zlib, and the file named no private library).

- 2026-12-25: 2.4.3 -> 2.5.4 (upstream minor release; the pre-rebuild update
  batch).
- 2026-12-30: 2.5.4's `src/ptex/PtexWriter.cpp` calls `unlink()` but includes
  `<unistd.h>` only under `#if defined(__FreeBSD__)`; with glibc another header
  brings it in, with musl not ("use of undeclared identifier 'unlink'"). The
  setup widens that condition to `|| defined(__linux__)` (sed, checked by
  grep). Not built.
