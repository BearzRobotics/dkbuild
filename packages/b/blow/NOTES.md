# blow

Sven Jähnichen's B.Low, an April Fools' joke from 2022 (released 2022-04-01): "the unique sample-based sound generator
plugin you always waited for. It blows out low sounds from below" (flatulence samples from freesound.org) on MIDI
notes. An LV2 instrument (MIDI in, audio out). One bundle, `/usr/lib/lv2/BLow.lv2`, with an X11/cairo UI and ten
samples (`inc/*.wav`, about 2 MB). Written because it is in docs/audio-plugins.md's batch 14; whether a joke plugin
belongs in the repository is the maintainer's call.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.2.0 (2022-03-31) is its only tag and GitHub release (read 2027-01-02). The release has no source asset with
submodules, so the recipe adds `BWidgets` from its own tarball, pinned to the commit the tag records
(sjaehn/BWidgets 160ab1ce0c2d, 2022-03-26). That BWidgets keeps pugl as a copy (BWidgets/BWidgets/pugl), no further
submodule.

## Licences

GPL-3.0 per LICENSE; the headers that carry one (and BWidgets') say "version 3, or (at your option) any later
version": GPL-3.0-or-later. pugl ISC (installed beside LICENSE). Samples CC0-1.0: the README credits ten freesound.org
uploads, all CC0, one per file that src/BLow.cpp loads.

inc/inspectorj.wav is in the tarball too, but the code never loads it and the README does not credit it (InspectorJ's
freesound uploads are usually CC BY, which would need attribution). The makefile installs inc/*.wav, so `setup`
deletes that one file rather than ship it without a known licence. inc/junkfood2121.flac is not installed (only
*.wav and *.png are).

## Build choices

- The makefile compiles the BWidgets sources it needs into the UI library; it appends to our CFLAGS/CXXFLAGS/LDFLAGS;
  no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- libsndfile loads the samples; fontconfig is used when pkg-config finds it.
- `make install` needs `PREFIX=/usr` again, so not `%make_install`; `STRIP=true`.
- Source edits, checked in `setup` (libc++ does not include headers transitively as libstdc++ does):
  `#include <ctime>` at the top of src/BLow.cpp (time()), `#include <array>` at the top of
  BWidgets/BWidgets/HPianoRoll.hpp (std::array), `#include <iterator>` at the top of BWidgets/BDevices/BDevices.hpp
  (std::inserter). Found by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not
  a dkbuild build); with them the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity: an
  instrument played by MIDI, and Audacity applies audio effects only.
- test.toml: an instrument (no audio input), so ffmpeg's lv2 filter has nothing to run through it; Carla's scanner
  loads and runs it (not run on the host: no Carla there).

## History (newest first)

- 1.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.

- 2027-01-02, the user: keep it (an April Fools plugin, said so in its summary).
