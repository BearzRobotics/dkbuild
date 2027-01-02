# boops

Sven Jähnichen's B.Oops, a glitch effect sequencer: up to 12 effect slots chosen from 32 effects (stutter,
reverse, tape start/stop/speed, scratch, bitcrush, decimate, filters, EQ, wah, flanger, phaser, ring modulator,
reverbs, delay, distortion, noise, crackles...) switched by extended step-sequencer patterns, on the live input or a
loaded sample. One bundle, `/usr/lib/lv2/BOops.lv2`, with an X11/cairo UI and 20 factory presets.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.8.2 (2021-09-03) is the newest tag and GitHub release (read 2027-01-02); the default branch has later commits
(2026-05) but no later tag. GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0-or-later (headers: "version 3, or (at your option) any later version"), BWidgets the same; pugl ISC;
src/Airwindows (Galactic, Infinity2, XRegion; Chris Johnson) MIT; src/ACE (Ardour's ACE reverb, README: "GPL2";
its COPYING is GPL-2.0, its LICENSE GPL-3.0; recorded as GPL-2.0-or-later, as in Ardour); src/minimp3.h CC0-1.0.
The Airwindows and ACE licence files are installed beside LICENSE.

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- Source edits, checked in `setup`: `#include <cstdlib>` at the top of src/Airwindows/XRegion.cpp and Galactic.cpp
  (rand(); libc++ does not pull <cstdlib> in as libstdc++ does), and `#include <iterator>` at the top of
  src/BWidgets/BDevices.hpp (std::inserter).
- minimp3.h has SSE2 code under `__SSE2__`, in the x86-64 baseline.
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3 (both load LV2
  effects).
- test.toml: the plugin requires the LV2 worker (work:schedule), which ffmpeg's lv2 filter does not give, so Carla's
  scanner loads and runs it (not run on the host: no Carla there).

## History (newest first)

- 1.8.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
