# wah-plugins

Fons Adriaensen's WAH-plugins: one LADSPA plugin, `autowah` (id 1949) in /usr/lib/ladspa/autowah.so, a wah pedal's
resonant filter plus an envelope follower that moves it with the playing (Freq, Mix, Drive, Decay, Range). Its LV2
port is in fomp.

## Source and licence

0.1.0 (2014-03-09, README), the latest on the author's downloads page. GPL-2.0-or-later (every source header;
COPYING is the GPL-2 text).

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O3 -ffast-math`, no
  -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency). The install target has no DESTDIR: the
  recipe installs autowah.so itself.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; ffmpeg's ladspa filter runs it over a sine.

## AppStream add-on (files/org.fenriros.ladspa.WAH.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
