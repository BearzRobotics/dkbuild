# rakarrack-plus

Rakarrack-Plus (Stazed; the continuation of Rakarrack by Josep Andreu, Ryan Billing and others): a guitar effects
processor. Built here, as upstream builds by default:

- `/usr/bin/rakarrack-plus`: the rack as a JACK program (FLTK 1.4 interface, ALSA MIDI, NSM, banks and presets), with
  its desktop entry, icons, man page and help; and the helper tools rakconvert, rakverb, rakverb2, rakgit2new
  (converting old banks, making reverb/convolution files).
- `/usr/lib/lv2/Rakarrack-Plus.lv2`: the whole rack as one LV2 plugin with an NTK editor (needs ntk, written with this
  recipe).
- `/usr/lib/lv2/RakarrackPlus.lv2`: the 50 effects as separate LV2 plugins (URIs
  `https://github.com/Stazed/rakarrack-plus#NAME`: eql, comp, dist, eco, chorus, ...), with factory presets and the
  reverb/echo/cabinet data files (also in /usr/share/RakarrackPlus.lv2 for the user's file dialogs).

CMake.

## Source

Release 1.4.1 (2026-03-21, the latest tag; GitHub Stazed/rakarrack-plus). The `Release-0.7.0`...`Release-1.0.5` tags
are the old series. PFFFT is in the tree. Nothing is downloaded at build time.

## Decisions

- **Every default part**: standalone, whole-rack LV2 (NTK), LV2 effects, NSM (liblo), SysEx, ALSA MIDI, PFFFT
  (upstream's default over FFTW), zita-resampler (upstream's default over libsamplerate). BUILD_CARLA_PRESETS stays off
  (upstream's default; it converts the banks into Carla preset files with a Python script).
- **ntk**: the whole-rack LV2 needs NTK, which was not in the tree; packages/n/ntk was written with this batch (its
  tag v1.3.1001 is a release, not a snapshot as docs/audio-plugins.md had it).
- **aconnect**: CMakeLists.txt refuses to configure without the aconnect program (alsa-utils, a hostdep), and the
  program runs it for MIDI auto-connect (a rundep).
- **CPU flags**: ENABLE_SSE/SSE2 add `-msse -msse2 -mfpmath=sse`, the x86-64 baseline; upstream's Release flags are
  `-O3 -ffast-math ... -ftree-vectorize` after the build's CFLAGS. No change.
- **`uint` on musl**: src/FX/MIDIConverter uses `uint`, which glibc's stdlib.h declares through sys/types.h and
  musl's does not; in the LV2 effects' build nothing else includes it (error found by the syntax check below). The
  setup's sed adds `#include <sys/types.h>` to MIDIConverter.h (checked with a grep).
- **FLTK under Wayland**: the FLTK program uses no X11 calls (those in rkrprocess_gui.cxx are only for NTK builds), so
  the tree's hybrid FLTK may run it natively under Wayland.
- **Tests**: upstream has none (`!check`). test.toml runs two LV2 effects over a sine in ffmpeg's lv2 filter and asks
  the program for its version (`--help` prints it and exits before opening JACK or a window).

## Default audio output (patches/jack-physical-ports.patch)

The program is JACK only (PipeWire's libjack here). It auto-connects its outputs out of the box ("Auto Connect Jack",
default on) to the port names in Settings, which default to jackd's "system:playback_1" and "system:playback_2"
(Config_fltk.C). Under PipeWire those names are not the default device's ports, so it would play to nothing. The patch
(src/jack.C) looks up the physical playback ports with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)`
and connects an output left at one of those two default names to the first (or second) of them; PipeWire's JACK lists
the default sink's ports first, and under jackd they are system:playback_1/2 as before. Names the user picked in
Settings are used as given; the Settings list simply shows no default as selected under PipeWire (cosmetic). Inputs:
"Auto Connect Jack In" is off by default, so no input is taken (the outputs-only rule, unchanged). MIDI input is not
auto-connected by default either. Not tested on a running system.

## AppStream add-on (files/org.fenriros.lv2.RakarrackPlus.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`. The program itself is in the catalog through its desktop entry (upstream's, with
search words added in install: guitar, effects, amp, distortion, reverb, delay, pedal).

## Checked without a build (2027-01-02)

`clang++ -std=c++11 -fsyntax-only -march=x86-64` with upstream's Release flags (clang 23, musl, libc++), against the
repository's ALSA, JACK (PipeWire), X11, Xft, Xpm, freetype, fontconfig, Cairo, liblo, libsndfile and LV2 headers,
FLTK 1.4.5's and zita-resampler 1.11.2's headers from their tarballs (neither is in repo/ yet) and NTK 1.3.1001's,
for the three parts (the program's sources, the LV2 effects' and the whole-rack plugin's with NTK): one error, the
`uint` above; with the sed and the patch, none. Not checked: configure, linking, running.

## Licences

- Rakarrack-Plus: GPL-2.0 ("version 2 of the GNU General Public License", no "or later": GPL-2.0-only).
- src/strlcpy (OpenBSD): ISC. src/EFX_common/pffft (Julien Pommier): the FFTPACK licence (BSD-style, no SPDX id:
  LicenseRef-pffft). smbPitchShift (Stephan M. Bernsee): the Wide Open License (LicenseRef-WOL). mayer_fft (Ron
  Mayer, via Pure Data): public-domain style notice.

## History (newest first)

- 1.4.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
