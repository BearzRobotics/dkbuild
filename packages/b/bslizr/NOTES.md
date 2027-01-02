# bslizr

Sven Jähnichen's B.Slizr (formerly B.Slicer), an LV2 effect that chops a stereo signal into a sequence of
slices in time with the host's tempo; each slice is levelled up or down, a step-sequencer (trance gate) effect. It is
B.Choppr's predecessor. One bundle, `/usr/lib/lv2/BSlizr.lv2`, with an X11/cairo UI (two skins).

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.2.16 (2021-06-06) is the newest GitHub release (read 2027-01-02). The repository's tag list also holds old
v0.x tags; 1.2.16 is the newest release tag. GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0-or-later (headers: "version 3, or (at your option) any later version"), BWidgets the same; pugl ISC.

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- One source edit, checked in `setup`: `#include <iterator>` at the top of src/BWidgets/BDevices.hpp (std::inserter;
  libc++ does not include <iterator> through its other headers as libstdc++ does).
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3 (both load LV2
  effects).
- test.toml: ffmpeg's lv2 filter runs the plugin on a stereo sine; the same command on the host build gave -21.1 dB (sound).

## History (newest first)

- 1.2.16 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
