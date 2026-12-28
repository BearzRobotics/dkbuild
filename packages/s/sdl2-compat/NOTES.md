# sdl2-compat

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/sdl2-compat/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.
2026-12-17: 2.32.74 -> 2.32.76 (patch release)

## History (newest first)

- 2.32.76 r2 (2026-12-28): /usr/lib/pkgconfig/sdl2.pc is a link to sdl2-compat.pc (whose Provides line names sdl2):
  mpv-devel, sdl2-image-devel, sdl2-mixer-devel, sdl2-ttf-devel, sdl2-net-devel and sdl2-gfx-devel depend on pc:sdl2,
  which no package provided, so none of them installed on the test machine. Not built.
