# g2reverb

Fons Adriaensen's g2reverb: one LADSPA plugin, `G2reverb` (id 1950) in /usr/lib/ladspa/g2reverb.so, a stereo reverb
built on Juhana Sadeharju's greverb algorithm (room size, reverb time, input bandwidth, damping, and levels for dry
sound, early reflections and tail). It was part of REV-plugins until 0.7.1, when upstream moved it to its own
package "for compatibility with older releases"; the zita-rev1 reverbs are in rev-plugins.

## Source and licence

0.7.1 (2014-03-09, README), the latest on the author's downloads page. GPL-2.0-or-later (every source header;
COPYING is the GPL-2 text).

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O2`, no -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency). The install target has no DESTDIR: the
  recipe installs g2reverb.so itself.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; through ffmpeg's ladspa filter it leaves a reverb tail
  (-30 dB) after a 0.5 s sine has ended.

## AppStream add-on (files/org.fenriros.ladspa.G2reverb.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.7.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
