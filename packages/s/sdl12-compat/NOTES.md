# sdl12-compat

Imported from Chimera Linux cports: main/sdl12-compat/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

## History (newest first)

- 1.2.78 r4 (2026-12-28): /usr/lib/pkgconfig/sdl.pc is a link to sdl12_compat.pc (whose Provides line names sdl):
  sdl-image-devel depend on pc:sdl, which no package provided, so none of them installed on the test machine. Not built.
