# fil-plugins

Fons Adriaensen's FIL-plugins: one LADSPA plugin, `Parametric1` (id 1970) in /usr/lib/ladspa/filters.so, a four-band
parametric equalizer. Each band has an on/off switch, frequency, bandwidth and gain; there is a global bypass and
gain. The second-order sections are Mitra-Regalia lattice filters, which stay stable while their parameters change.
Its LV2 port is in fomp.

## Source and licence

0.3.0 (2009-06-09), the latest on the author's downloads page. GPL-2.0-or-later (every source header; COPYING is the
GPL-2 text).

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O3`, no -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency). The install target has no DESTDIR: the
  recipe installs filters.so itself.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; ffmpeg's ladspa filter runs it over a sine.

## AppStream add-on (files/org.fenriros.ladspa.FIL.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.3.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
