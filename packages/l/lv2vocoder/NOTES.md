# lv2vocoder

Nedko Arnaudov's LV2 port (2007) of Achim Settelmeier's and Josh Green's vocoder (the LADSPA "VocoderLADSPA" of the
1990s/2000s): one plugin, URI `http://home.gna.org/lv2vocoder/1`, installed as /usr/lib/lv2/vocoder.lv2. Two audio
inputs, the formant (a voice) and the carrier (a synth or noise), one output; up to 16 bands (150 Hz to 5.8 kHz),
a level per band. No UI of its own.

For a singer: the classic "robot voice" of Kraftwerk and Daft Punk: sing into the formant input while a synth plays
the chords into the carrier. It needs a host that routes two signals into one effect (Ardour's sidechain/plugin
pins, Carla's patchbay, Gjallar).

## Source

Upstream is gone: gna.org (download.gna.org/lv2vocoder) closed in 2017, and there is no other copy of the release.
This is Debian's copy of the last release, version 1 (`lv2vocoder_1.orig.tar.bz2` from deb.debian.org's pool, as
Debian 1-6 uses; unchanged since 2010), opted in by the maintainer (2027-01-01: the Debian-orig-only items of
docs/audio-plugins.md). homepage points at Debian's source browser for the same reason.

## Debian's patches (patches/, from lv2vocoder_1-6.debian.tar.xz, unchanged)

- 0001-fix_symbols.patch (by the upstream author): the 16 band-level ports had symbols that start with a digit
  ("150", "1k1"), which LV2 forbids (a symbol is a C identifier); hosts and validators reject or mangle them.
  Renamed to level_150 ... level_5k8 (the port indexes are unchanged). Needed.
- 0002-pass_flags.patch: `CFLAGS +=` instead of `=`, so the build's CFLAGS (ours: -O2, -march=x86-64) reach the
  compiler. Needed.
- 2000-cross.patch: link with `$(CXX)` instead of the hard-coded `g++` (which this system does not have), and
  `$(PKG_CONFIG)`. Needed; the recipe then passes CXX="$CC" so the C plugin links with the C compiler and does not
  depend on libc++.
- Not applied: 1000-FR_translation.patch (French names in the Turtle file; not needed to build).

## Build choices

- GNUmakefile (sed + grep in build): `pkg-config --cflags lv2core` → `lv2`: lv2core.pc was LV2's core package
  before the specifications were merged; lv2 1.x installs only lv2.pc, so the query failed and gave no flags (the
  headers are in /usr/include anyway: `#include <lv2.h>`, still installed by lv2 1.18).
- No CPU flags upstream.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): the three patches apply with `patch -Np1`,
  the sed matches, `make CC=clang CXX=clang` builds without a warning against lv2 1.18.10 (DT_NEEDED: libc only),
  and the test.toml script gives "sound" (-18 dB) for a voice over noise and "silence" (-91 dB) for a silent
  formant through ffmpeg's lv2 filter.

## Licences

GPL-2.0-only: vocoder.c says "version 2 of the License" with no "or later" (so does debian/copyright);
docs/audio-plugins.md's row said GPL-2.0-or-later, which is wrong. gpl.txt is installed.

## AppStream add-on (files/org.fenriros.lv2.Vocoder.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (through Carla), `org.audacityteam.Audacity`,
`org.audacityteam.Audacity3` and `org.zrythm.Zrythm` (Gjallar). Keywords: vocoder, voice, vocals, singing, robot
voice, talkbox, microphone, synthesizer.

## History (newest first)

- 1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
