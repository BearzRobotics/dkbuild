# jemalloc

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/jemalloc/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

## History (newest first)

- 5.4.0 r1 (2026-12-28): configure is given ac_cv_func_sbrk=no, so DSS (sbrk) allocation is off: musl's sbrk refuses to
  grow the heap, and 5.4.0's new test_dss_primary_alloc_real_sbrk failed the check in the world build ("Expected primary
  DSS allocation"). setup checks that JEMALLOC_DSS is undefined. Not built.
- 5.4.0: exceptionspec.patch is gone: upstream has it (a *-*-linux-musl* host case in configure.ac, and
  JEMALLOC_SYS_NOTHROW empty on non-glibc Linux).
- 2026-12-25: 5.3.0 -> 5.4.0 (upstream minor release; the pre-rebuild update batch).
