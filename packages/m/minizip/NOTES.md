# minizip

Imported from Chimera Linux cports (main/minizip/template.py; cports is
BSD-2-Clause, Copyright (c) Chimera Linux contributors) by
`dkbuild import-cbuild`.

- 2026-12-25: 1.3.1 -> 1.4 (upstream minor release; the pre-rebuild update
  batch).
- 2026-12-30: r2. zlib 1.4's `minizip.pc.in` changed `Cflags` from
  `-I${includedir}/minizip` to `-I${includedir}`, while the headers are still
  installed in `/usr/include/minizip`. assimp includes `<unzip.h>` and stopped
  with "'unzip.h' file not found". The setup puts 1.3's `Cflags` back with a
  sed (checked by `grep`), so both `<unzip.h>` and `<minizip/unzip.h>` resolve
  for every consumer. Not built.
