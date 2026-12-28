# gtk+2

GTK 2: the last 2.x release (2.24.33), kept for the programs that never moved
to GTK 3: Pidgin 2.14 and HexChat 2.16 in this tree. X11 only (GTK 2 has no
Wayland backend). Alpine's gtk+2.0 recipe, with the same fixes for a modern
toolchain.
Left out, with reasons:
 - introspection (--disable-introspection): the Gtk-2.0 typelib clashes with
   the Gtk-3.0 one for every consumer, and nothing here uses it.
 - gtk-doc: the API manual is not built (needs gtk-doc and a long build).
Conflicts avoided: gtk+3 owns /usr/bin/gtk-update-icon-cache (and its man
page): the copy GTK 2 installs is removed.
Compiler flags: GTK 2 predates clang's errors on implicit function
declarations / int conversions in some of its old code; they are demoted to
warnings here (the same as Alpine's -Wno-error switches).

## History (newest first)

- 2.24.33 r6 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`)
  name python3 after install, followed by a check that none is left. FenrirOS installs python3 only; dktest on the test
  machine found /usr/bin/gtk-builder-convert. Not built.
