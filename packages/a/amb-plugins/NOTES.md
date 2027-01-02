# amb-plugins

Fons Adriaensen's AMB-plugins: Ambisonic (Furse-Malham B-format) LADSPA plugins, in /usr/lib/ladspa:

- ambisonic0.so: `Tricardioid-to-AMB`, `Virtualmic` (a virtual stereo microphone), `UHJ-encoder`, `UHJ-decoder`.
- ambisonic1.so: first order mono and stereo panners, rotator, and square, hexagon and cube speaker decoders (with
  phase-aligned shelf filters and distance compensation).
- ambisonic2.so, ambisonic3.so: mixed and full second and third order panners and rotators (the third order ones
  by Jörn Nettingsmeier).

README has the channel orders and hints for using them in Ardour.

## Source and licence

0.8.1 (2010-11-14), the last release of this set. GPL-2.0-or-later (every source header; COPYING is the GPL-2 text).

Upstream's downloads page marks AMB-plugins DEPRECATED; its successor there is AMB1-plugins 0.3.0 (2020-03-25,
`hoa1tools.so`: SN3D mono and stereo panners, a Z rotator and a dominance processor, in the Ambix format, GPL-3.0-or-
later), a different and smaller set, not a new version of this one. This recipe keeps AMB-plugins, the item in
docs/audio-plugins.md (the one other distributions ship, and the only one with the decoders and UHJ coders that
existing sessions use). AMB1-plugins would be its own package (amb1-plugins); not written: the maintainer's call.

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O3`, no -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency). The install target has no DESTDIR (and
  removes old files from /usr/lib/ladspa): the recipe installs the four .so itself.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; ffmpeg's ladspa filter lists the 18 plugins and the
  first order mono panner turns a sine into four B-format channels with sound.

## AppStream add-on (files/org.fenriros.ladspa.AMB.metainfo.xml)

Extends the hosts that load LADSPA plugins: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.8.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
