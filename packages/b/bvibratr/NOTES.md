# bvibratr

Sven Jähnichen's B.Vibratr, "a flavoured vibrato as an instrument LV2 plugin": a pitch vibrato (three oscillators,
wavetables, an ADSR envelope) with an optional parallel tremolo, triggered by MIDI notes on chosen channels or playing
all the time. It takes a stereo audio input and a MIDI input. One bundle, `/usr/lib/lv2/BVibratr.lv2`, with an
X11/cairo UI and two example wavetables (`inc/*.wvt`).

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

v1.2.0 (2026-03-03) is the newest tag and GitHub release (read 2027-01-02). The release has no source asset with
submodules, so the recipe adds them from their own tarballs, pinned to the commits the tag records:

- `src/BWidgets` → sjaehn/BWidgets e04aededd8dd (2026-03-03);
- BWidgets' own `pugl` submodule → lv2/pugl 9b5a0871c1a8 (2023-02-18).

BChoppr 1.12.8 and BAngr 1.6.4 record the same two commits.

## Licences

GPL-3.0-or-later (LICENSE is GPL-3.0's text; the headers that carry one say "version 3, or (at your option) any later
version"), BWidgets the same; pugl ISC (installed beside LICENSE).

## Build choices

- The makefile builds BWidgets as static libraries and links them into the UI; it appends to our
  CFLAGS/CXXFLAGS/LDFLAGS and adds no CPU flags (`OPTIMIZATIONS ?= -O3 -ffast-math`, kept). No intrinsics.
- libsndfile: the UI loads wavetables from audio files; fontconfig is used when pkg-config finds it.
- Upstream's makefile also links the DSP library with x11/cairo/sndfile (`DSPLIBS` adds `GUI_LIBS`); left as it is.
- `STRIP=true`; `make install` needs `PREFIX=/usr` again, so not `%make_install`. (CMakeLists.txt also exists; the
  makefile is upstream's documented build.)
- No upstream source is changed. Compiled against the repository's headers with clang/libc++ on the host
  (2027-01-02, not a dkbuild build): DSP and UI compiled and linked with no change.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3:
  it is an audio effect, and it can be set to play its vibrato without MIDI (README "Step 2"), which is how Audacity
  would use it.
- test.toml: the plugin asks for the LV2 worker (work:schedule), which ffmpeg's lv2 filter does not give, so Carla's
  scanner loads and runs it (not run on the host: no Carla there).

## History (newest first)

- 1.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
