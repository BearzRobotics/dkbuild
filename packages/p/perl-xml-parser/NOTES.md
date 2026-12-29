# perl-xml-parser

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/perl-xml-parser/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.

## History (newest first)

- 2.61 r1 (2026-12-28): 2.47 -> 2.61 (upstream minor release; the pre-rebuild update batch).
  Makefile.PL now loads File::ShareDir::Install, so it is a hostdep (perl-file-sharedir-install, new); the world failed
  without it. Not built.
