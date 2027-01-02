# talentedhack

TalentedHack (Jeremy Salwen): an LV2 port of Tom Baran's Autotalent (packages/a/autotalent, LADSPA) with MIDI pitch
output (the detected note), MIDI input (sing to the notes played), pull-to-in-tune separated from snap-to-scale,
FFTW for the transforms and the MPM pitch detector. One plugin, `urn:jeremy.salwen:plugins:talentedhack`, installed as
/usr/lib/lv2/talentedhack.lv2. No UI of its own: hosts show its controls (mix, pull to in tune, smooth pitch, the
twelve scale notes in and out, formant correction, an LFO, concert A).

For a singer: it is a real-time autotune. "Pull To In Tune" (default 0) is the correction strength; the in-scale
notes default to C major. Upstream's readme says its formant corrector is broken (left off by default).

## Source

Release tag v1.92 (2022-02-14), the last; unmaintained since. Plain C99 and a Makefile, fftw3f (single precision).

## Build choices

- The Makefile's CFLAGS (`-O3 -g`) and LDFLAGS (`-g -shared`) are replaced on the make command line by ours plus
  what the build needs (C99, -fPIC, fftw3f's flags; -shared). `DEBUG=` drops -g. No CPU flags upstream.
- The link line also names `fftw3` (double precision), which nothing uses: `-Wl,--as-needed` keeps it out of the
  plugin's DT_NEEDED.
- Upstream's `install` copies to ~/.lv2: the recipe installs the bundle itself.
- No upstream source is changed. The old include paths (`lv2.h`, `lv2/lv2plug.in/ns/ext/...`) are still installed
  by lv2 1.18 (its compatibility headers).
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): all files compile with clang
  -std=c99 -march=x86-64 against lv2 1.18.10 and fftw 3.3.10 from repo/ without a warning, the plugin links with
  `--no-undefined`, and ffmpeg's lv2 filter runs it: a 210 Hz sine with pitchpull_amount=1 comes out at about
  217 Hz (an autocorrelation estimate), so does a 225 Hz one; 218 Hz stays. The same happens with autotalent, whose
  algorithm this is.

## Licences

talentedhack.c (Autotalent's code) and uri-map.h say GPL "version 2, or (at your option) any later version"; the
other files have no header and fall under the repository's LICENSE, the GPLv3 text with no version statement
(GPLv3 section 14: any version may then be chosen). Hence `GPL-2.0-or-later AND GPL-3.0-or-later`.

## AppStream add-on (files/org.fenriros.lv2.TalentedHack.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (through Carla), `org.audacityteam.Audacity`
(Audacity 4 loads LV2), `org.audacityteam.Audacity3` and `org.zrythm.Zrythm` (Gjallar). Keywords for a singer:
voice, vocals, singing, autotune, pitch correction, tuning, microphone. Not EasyEffects: it loads only the plugins it
names itself (packages/e/easyeffects NOTES.md).

## History (newest first)

- 1.92 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
