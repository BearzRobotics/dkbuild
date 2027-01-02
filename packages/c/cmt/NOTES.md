# cmt

The Computer Music Toolkit (Richard Furse and contributors, the LADSPA authors): one LADSPA library,
/usr/lib/ladspa/cmt.so, with about 70 plugins: amplifiers, echo and feedback delay lines (up to 60 s), Canyon
Delay, one-pole low/high-pass filters, Freeverb 3, compressors, expanders and limiters (peak and RMS), hard gate,
Lo Fi, Disintegrator, Sledgehammer, envelope trackers, granular scatter, ambisonic encoders, decoders and rotators
(B-Format, FMH), white and pink noise, sine oscillators, and synth voices (organ, analogue, phase modulation,
syndrum, TB-303 style VCF).

## Source

1.18 (2021-09-10), the latest, from ladspa.org (the server sometimes drops connections; a second fetch works).
Debian's cmt_1.18.orig.tar.gz has the same files, packed differently (another sha256).

## Build choices

- Built in src/ with the `plugin` target (the Makefile's `install` copies to /usr/lib/ladspa/ without DESTDIR).
- The Makefile sets CFLAGS (and CXXFLAGS = CFLAGS) to -Wall -Werror -O2 -fPIC: on the command line they are ours
  plus -Wall -fPIC. -Werror is left out: clang 23 warns about disintegrator.cpp (an int-to-float conversion of
  INT_MAX) and a future compiler will warn about more.
- The link rule is `$(CXX) -shared $(CFLAGS) ... -s -Wl,--version-script=gcc_exports.map` with no LDFLAGS: our
  LDFLAGS (linker, relro/now) are in CFLAGS so the link gets them, with -Wno-unused-command-line-argument for the
  compile lines. The link's -s strips the plugin; dkbuild would strip it anyway.
- ladspa.h is ladspa-sdk's (the tarball has none). No source changes, no CPU flags.
- Checked on the maintainer's machine (2027-01-01, musl, clang 23, libc++; not a dkbuild build): the build script
  compiles cmt.so with `-Wl,--no-undefined` and BIND_NOW; ffmpeg's ladspa filter lists the plugins; `lpf` (default
  cutoff 440 Hz) passes a 100 Hz sine (-18.3 dB out of -18.1) and takes an 8 kHz one down to -42.8 dB.

## Licences

GPL-2.0-or-later (the source headers; doc/COPYING is GPL 2, doc/license.html explains that hosts of any licence may
load it). The Freeverb code (src/freeverb) is public domain.

## AppStream add-on (files/org.fenriros.ladspa.CMT.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity
3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar (LV2/VST3/CLAP), not EasyEffects (it loads only
DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 1.18 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
