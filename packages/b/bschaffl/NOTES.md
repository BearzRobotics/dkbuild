# bschaffl

Sven Jähnichen's B.Schaffl, a groove quantizer: a slider/shape-controlled MIDI amp and time-stretch plugin
that gives sequenced MIDI notes swing, shuffle, accents and randomness. MIDI in and out, no audio. One bundle,
`/usr/lib/lv2/BSchaffl.lv2`, with an X11/cairo UI.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.4.10 (2022-06-21) is the newest tag and GitHub release (read 2027-01-02). GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0-or-later (headers: "version 3, or (at your option) any later version"), BWidgets the same; pugl ISC.

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- Source edits, checked in `setup`: `#include <cstdlib>` at the top of src/BSchaffl.cpp (rand()/RAND_MAX; libc++ does
  not pull <cstdlib> in as libstdc++ does) and `#include <iterator>` at the top of src/BWidgets/BDevices.hpp
  (std::inserter).
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity: it is a MIDI plugin
  and Audacity applies audio effects only.
- test.toml: a MIDI plugin (no audio ports), so ffmpeg cannot run it; Carla's scanner loads and runs it (not run on
  the host: no Carla there).

## History (newest first)

- 1.4.10 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
