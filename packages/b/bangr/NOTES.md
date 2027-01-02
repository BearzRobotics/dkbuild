# bangr

Sven Jähnichen's B.Angr, an LV2 effect "for extreme soundmangling": a multi-bandpass distortion built on Airwindows'
XRegion that cross-fades between four settings, automatically or under the user's control (an XY cursor). One bundle,
`/usr/lib/lv2/BAngr.lv2`, with an X11/cairo UI.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.6.4 (2026-03-07) is the newest tag and GitHub release (read 2027-01-02). The release has no source asset with
submodules, so the recipe adds them from their own tarballs, pinned to the commits the tag records:

- `src/BWidgets` → sjaehn/BWidgets e04aededd8dd (2026-03-03; after BWidgets' 1.7.0 tag);
- BWidgets' own `pugl` submodule → lv2/pugl 9b5a0871c1a8 (2023-02-18).

BChoppr 1.12.8 and BVibratr 1.2.0 record the same two commits.

## Licences

GPL-3.0-or-later (LICENSE is GPL-3.0's text; the headers say "version 3, or (at your option) any later version"),
BWidgets the same; pugl ISC; src/Airwindows (XRegion, Chris Johnson) MIT. The pugl and Airwindows licence files are
installed beside LICENSE.

## Build choices

- The makefile builds BWidgets (cairoplus, pugl, bwidgetscore) as static libraries and links them into the UI. It
  appends to our CFLAGS/CXXFLAGS/LDFLAGS and adds no CPU flags (`OPTIMIZATIONS ?= -O3 -ffast-math`, kept), so our
  -march=x86-64 decides. No intrinsics in the sources.
- fontconfig is used when pkg-config finds it, so it is a builddep; BWidgets' makefile asks pkg-config for sndfile's
  flags too, so libsndfile-devel is needed.
- `STRIP=true` (the makefile strips otherwise); `make install` needs `PREFIX=/usr` again, so not `%make_install`.
- Two source edits, each checked in `setup`:
  - `#include <cstdlib>` at the top of src/Airwindows/XRegion.cpp: it calls rand(), and libc++ does not pull
    <cstdlib> in through the headers it includes as libstdc++ does ("use of undeclared identifier 'rand'").
  - `isnanf(value)` → `std::isnan(value)` in src/BAngrGUI.cpp: isnanf is a glibc extension, musl has none.
  Both found by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build); with them the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3.
- test.toml: ffmpeg's lv2 filter runs the plugin on a stereo sine (it needs only urid:map). The same command on the
  host build gave -22.1 dB (sound).

## History (newest first)

- 1.6.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
