# gmsynth-lv2

gmsynth.lv2: Robin Gareus's (x42) General MIDI Synth, the "General MIDI Synth" instrument that Ardour's own
binaries bundle: an LV2 instrument that plays all 16 MIDI channels (channel 10 drums) with a built-in FluidSynth and
its own soundfont, GeneralUser_LV2.sf2 (S. Christian Collins's GeneralUser GS 2.0.x, 32 MB, in the bundle). It answers
bank/program changes, and gives Ardour the instrument names (midnam) and bank/patch notifications. No UI of its own;
no standalone program. It is not in the x42-plugins tarball, hence its own recipe. One bundle:
/usr/lib/lv2/gmsynth.lv2.

## Source

v0.6.4 (2026-01-25) is the newest tag (the GitHub tag archive: x42 publishes no other for gmsynth).
The archive has no .git, so the version the Makefile asks `git describe` for is given (`gmsynth_VERSION=0.6.4`); it
becomes the plugin's LV2 minor version (1544, even for a tagged release; checked at install).

## Bundled FluidSynth and soundfont

- fluidsynth/ is upstream's stripped-down FluidSynth 2.1.0 (library only), compiled into the plugin with hidden
  visibility so the plugin is self-contained and real-time safe in the way x42 wants (fluidsynth/README); the system
  fluidsynth is not used. Not a separate library: nothing else links it.
- sf2/GeneralUser_LV2.sf2 is loaded from the bundle path; the tree's soundfont-generaluser-gs (2.0.3, in
  /usr/share/soundfonts) is a newer GeneralUser GS, but gmsynth is made for its own copy, so it keeps it (32 MB twice
  on a system with both).

## Licences

`GPL-2.0-or-later AND LGPL-2.0-or-later AND custom`: src/gmsynth.c GPL-2.0-or-later (COPYING, installed); FluidSynth
LGPL-2.0-or-later (fluidsynth/README, installed as doc); GeneralUser GS its own licence ("use without restriction ...
modify ... redistribute", as soundfont-generaluser-gs records it as `custom`; sf2/README installed as the licence).

## Build choices

- OPTIMIZATIONS given as in x42-plugins: replaces the Makefile's `-msse -msse2 -mfpmath=sse -O3` on x86 so our
  CFLAGS decide; `-ffast-math -fno-finite-math-only` kept. STRIP=true: the packager strips.
- Needs glib (FluidSynth's threads and hashes) and LV2 headers. No source change. `clang -fsyntax-only -std=gnu99
  -march=x86-64` passes on gmsynth.c and every FluidSynth file the Makefile compiles, against the repository's LV2
  and glib headers.

## Add-on

files/org.fenriros.lv2.gmsynth.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms and org.zrythm.Zrythm
(an instrument: not Audacity).

## History (newest first)

- 0.6.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
