# ganv

Ganv (David Robillard): an interactive canvas widget for GTK 2 (C, with gtkmm C++ bindings) for "boxes and lines"
interfaces: modules with ports, and the connections between them. Patchage (and drobilla's Ingen) draw with it.
Layout by Graphviz (`HAVE_AGRAPH`) and by its own force-directed layout (`GANV_FDGL`, the "sprung layout" in
Patchage).

Needed by patchage (audio-plugins batch 30).

## Source

Release 1.8.2 (2022-08-13, the latest; download.drobilla.net, the tarball drobilla signs). Nothing downloaded at build
time; no subprojects.

## Decisions

- **gir disabled**: the introspection data would include Gtk-2.0's, and gtk+2 is built without introspection (its
  NOTES.md: the Gtk-2.0 typelib clashes with Gtk-3.0's for every consumer). Nothing in the tree uses Ganv from
  Python/GI. (ganv's gir step would also pass `-lstdc++` to g-ir-scanner, which libc++ does not have.)
- graphviz and fdgl named as enabled; `nls` stays automatic: musl has dgettext in libc, `find_library('intl')` finds
  no libintl and is not required, and the dgettext check compiles, so ganv uses dgettext as it does elsewhere.
- Shared and static library (`%meson`'s `default_library=both`; upstream supports both on non-Windows,
  meson/library/meson.build). `GANV_STATIC` is only set for a static-only build and changes nothing on ELF.
- No tests upstream (`!check`): `src/ganv_test.c` and `ganv_test.py` are not built or run by meson.build.

## Checked without a build (2027-01-02)

`clang -std=c99` and `clang++ -std=c++11 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of every library
source (src/*.c, Canvas.cpp, Port.cpp) with `HAVE_AGRAPH`, `GANV_FDGL` and the marshal header made by the host's
glib-genmarshal, against gtkmm 2.24.5's headers (from its tarball; gtkmm2.4 is not built yet), graphviz 16, GTK 2
and the *mm libraries from repo/: no errors. Not checked: linking, running.

## Licences

GPL-3.0-or-later (COPYING; build files CC0-1.0 OR GPL-3.0-or-later / ISC).

## History (newest first)

- 1.8.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
