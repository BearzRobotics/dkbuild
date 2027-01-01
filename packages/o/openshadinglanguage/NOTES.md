# openshadinglanguage

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/openshadinglanguage/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
2026-12-25: 1.15.6.0 -> 1.16.2.0 (upstream minor release; the pre-rebuild update batch). Not built.

- 1.16.2.0 r1 (2027-01-01): the first build stopped in setup. 1.16.2 has upstream's own LLVM 23 support: the LLVM range
  ends at 23.9, UnifyFunctionExitNodes.h is not included, and the TargetOptions fast-math fields are under
  `#if OSL_LLVM_VERSION < 230`. The three edits 1.15.6 needed (range, include, #if around the five assignments) are
  gone; the last one wrapped the guarded lines again and its count (5) found 7. Checked against the 1.16.2 source. Not
  built.
