# autotalent

Autotalent (Thomas A. Baran, MIT): the original free real-time autotune, one LADSPA plugin (label `autotalent`, id
4262) in /usr/lib/ladspa/autotalent.so. Pitch detection by autocorrelation, correction to the notes of a chosen
scale (strength and smoothness), pitch shift and scale rotation, an LFO for vibrato, formant correction and warp,
concert A. TalentedHack (packages/t/talentedhack) is its LV2 port.

For a singer: the default correction strength is 1 and the scale is C major (the twelve note controls: 0 in, -1 out).

## Source

Version 0.2 (tarball dated 2012-06-14; the code says March 2010), the last; unmaintained since. The author's site
(tombaran.info) answers only http; the sha256 pins the file.

## Build choices

- Upstream's Makefile hard-codes CC=gcc and its CFLAGS/LDFLAGS: all three are given on the make command line
  (%make gives CC). CFLAGS: ours, plus -c (the rule compiles with $(CFLAGS) alone), -fPIC -DPIC, and upstream's
  -ffast-math -funroll-loops; not -O3 (ours is -O2), not -fstrength-reduce (a GCC flag clang ignores with a warning).
- LDFLAGS keep upstream's `-nostartfiles -shared -Wl,-Bsymbolic -lc -lm`: autotalent.c defines `_init()`/`_fini()`
  (the old LADSPA way to build the descriptor), which the loader runs as DT_INIT/DT_FINI; -nostartfiles keeps crti's
  own `_init` out. Upstream's `-lrt` is dropped: nothing uses it (musl has it in libc).
- The tarball's own ladspa.h (LADSPA 1.1, LGPL-2.1-or-later) is used: the Makefile's rule depends on it, and it is
  the same API as ladspa-sdk's header.
- No upstream source is changed. No CPU flags upstream.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles with clang -march=x86-64 (three
  unused-variable warnings), links with `--no-undefined`, and ffmpeg's ladspa filter lists its 27 controls and runs
  it: a 210 Hz sine comes out at about 217 Hz, a 218 Hz one stays (the same as talentedhack).

## Licences

autotalent.c: GPL-2.0-or-later. mayer_fft.c/.h (Ron Mayer's FFT, taken from Pure Data): BSD-3-Clause
(COPYING-mayer_fft). ladspa.h: LGPL-2.1-or-later.

## AppStream add-on (files/org.fenriros.ladspa.Autotalent.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 3;
Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar (LV2/VST3/CLAP). Keywords for a singer: voice, vocals,
singing, autotune, pitch correction, tuning, microphone.

## History (newest first)

- 0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
