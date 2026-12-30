# perl-xml-parser

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/perl-xml-parser/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.

## History (newest first)

- 2.61 r2 (2026-12-30): XML::Parser::Expat 2.61 has `use File::ShareDir ();` (for its encoding maps, installed
  under auto/share/dist/XML-Parser), so loading XML::Parser needs File::ShareDir at run time: rundep
  perl-file-sharedir (new, with perl-class-inspector). Without it intltool's configure stopped at "XML::Parser perl
  module is required for intltool"; r1's own build log warned "prerequisite File::ShareDir 0 not found". Not built.
- 2.61 r1 (2026-12-28): 2.47 -> 2.61 (upstream minor release; the pre-rebuild update batch).
  Makefile.PL now loads File::ShareDir::Install, so it is a hostdep (perl-file-sharedir-install, new); the world failed
  without it. Not built.
