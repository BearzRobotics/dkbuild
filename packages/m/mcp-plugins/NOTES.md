# mcp-plugins

Fons Adriaensen's MCP-plugins, LADSPA, in /usr/lib/ladspa:

- mvclpf24.so: `Mvclpf-1` to `Mvclpf-4`, four versions of a digital model of Robert Moog's voltage-controlled
  24 dB/octave ladder lowpass filter, including its non-linear elements (audio-rate frequency and FM inputs).
- mvchpf24.so: `Mvchpf-1`, the Moog highpass.
- cs_phaser.so: `Phaser1` (CSound's phaser1, external modulation) and `Phaser1+LFO`.
- cs_chorus.so: `Chorus1`, `Chorus2` (upsampled delay lines) and `TripleChorus`, after Sean Costello's CSound
  orchestra.

Their LV2 ports are in fomp.

## Source and licence

0.4.0 (2009-04-26), the latest on the author's downloads page. GPL-2.0-or-later (every source header; COPYING is
the GPL-2 text).

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O3`, no -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency).
- The Makefile's install target copies to /usr/lib/ladspa without DESTDIR: the recipe installs the four .so itself.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; ffmpeg's ladspa filter lists the ten plugins and runs
  Chorus1 and Phaser1+LFO over a sine (sound comes out). Some control ports have no default, which ffmpeg
  insists on being given; Ardour and Carla use the range's lower bound.

## AppStream add-on (files/org.fenriros.ladspa.MCP.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.4.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
