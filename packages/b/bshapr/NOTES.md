# bshapr

Sven Jähnichen's B.Shapr, a beat/envelope shaper: up to four drawn shapes, synced to the host's beat,
drive level, stereo balance, width, low/high-pass filters, pitch shift, delay, distortion and decimation. Two plugins
in one bundle, `/usr/lib/lv2/BShapr.lv2`: B.Shapr and B.Shapr (CV), which takes its shapes from CV inputs; both have
an X11/cairo UI.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

v0.13 (2021-06-06) is the newest tag and GitHub release (read 2027-01-02); upstream's default branch has had no
commit since 2021-06-20. GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0-or-later (LICENSE is GPL-3.0's text; headers say "version 3, or (at your option) any later version"),
BWidgets the same; pugl ISC (installed beside LICENSE).

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- One source edit, checked in `setup`: `#include <iterator>` at the top of src/BWidgets/BDevices.hpp, which uses
  std::inserter; libc++ does not include <iterator> through its other headers as libstdc++ does.
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3 (both load LV2
  effects).
- test.toml: ffmpeg's lv2 filter runs B.Shapr (it needs only urid:map) on a stereo sine; the same command on the host
  build gave -21.1 dB (sound).

## History (newest first)

- 0.13 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
