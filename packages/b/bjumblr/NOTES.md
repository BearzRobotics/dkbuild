# bjumblr

Sven Jähnichen's B.Jumblr, a pattern-controlled audio stream / sample re-sequencer: a step pattern decides
which part of the recent input (or of a loaded sample: WAV, FLAC, OGG, MP3 via libsndfile and minimp3) plays at each
step, for glitch and stutter effects. One bundle, `/usr/lib/lv2/BJumblr.lv2`, with an X11/cairo UI.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.6.8 (2021-09-10) is the newest GitHub release (read 2027-01-02). GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0-or-later (headers: "version 3, or (at your option) any later version"), BWidgets the same; pugl ISC;
src/minimp3.h CC0-1.0 (public-domain dedication).

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- One source edit, checked in `setup`: `#include <iterator>` at the top of src/BWidgets/BDevices.hpp (std::inserter;
  libc++ does not include <iterator> through its other headers as libstdc++ does).
- minimp3.h has SSE2 code under `__SSE2__`, which is in the x86-64 baseline; nothing beyond it.
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3 (both load LV2
  effects).
- test.toml: the plugin requires the LV2 worker (work:schedule) for loading samples, which ffmpeg's lv2 filter does
  not give, so Carla's scanner loads and runs it (not run on the host: no Carla there).

## History (newest first)

- 1.6.8 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
