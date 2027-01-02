# bchoppr

Sven Jähnichen's B.Choppr, an LV2 effect that cuts the audio stream into a repeated sequence of up to 16 chops; each
chop is levelled (gated) or panned left/right, in time with the host's tempo. It is B.Slizr's successor. One bundle,
`/usr/lib/lv2/BChoppr.lv2`, with an X11/cairo UI and seven factory presets (the `BChoppr_*.ttl` files).

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.12.8 (2026-03-14) is the newest tag and GitHub release (read 2027-01-02). The release has no source asset with
submodules, so the recipe adds them from their own tarballs, pinned to the commits the tag records:

- `src/BWidgets` → sjaehn/BWidgets e04aededd8dd (2026-03-03; after BWidgets' 1.7.0 tag, the commit the tag points at);
- BWidgets' own `pugl` submodule → lv2/pugl 9b5a0871c1a8 (2023-02-18).

BAngr 1.6.4 and BVibratr 1.2.0 record the same two commits.

## Licences

GPL-3.0-or-later (LICENSE is GPL-3.0's text; the source headers say "version 3, or (at your option) any later
version"), BWidgets the same; pugl ISC (its COPYING is installed beside LICENSE).

## Build choices

- The makefile builds BWidgets (cairoplus, pugl, bwidgetscore) as static libraries and links them into the UI. It
  appends to our CFLAGS/CXXFLAGS/LDFLAGS and adds no CPU flags (`OPTIMIZATIONS ?= -O3 -ffast-math`, kept: upstream's
  DSP is written for it), so our -march=x86-64 decides. No intrinsics in the sources.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep. BWidgets' makefile asks
  pkg-config for sndfile's flags too, so libsndfile-devel is needed even though B.Choppr does not load files.
- `STRIP=true`: the makefile strips the `.so` files itself otherwise. `make install` needs `PREFIX=/usr` again, so
  not `%make_install`.
- No upstream source is changed. Compiled against the repository's headers with clang/libc++ on the host
  (2027-01-02, not a dkbuild build): DSP and UI compiled and linked with no change.
- Not built in dkbuild yet.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3
  (both load LV2 effects).
- test.toml: ffmpeg's lv2 filter runs the plugin on a stereo sine (it needs only urid:map, which ffmpeg gives). The same
  command on the host build gave -21.1 dB (sound).

## History (newest first)

- 1.12.8 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
