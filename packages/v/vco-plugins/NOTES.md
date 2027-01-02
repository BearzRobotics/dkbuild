# vco-plugins

Fons Adriaensen's VCO-plugins: three anti-aliased oscillators built from precomputed band-limited Dirac pulses, in
/usr/lib/ladspa/blvco.so: `Pulse-VCO` (id 1952, impulses: a flat spectrum), `Saw-VCO` (1953) and `Rec-VCO` (1954,
variable-width rectangle). They have audio-rate frequency and FM inputs, for modular hosts (Carla, Ardour's
plugin chains, AlsaModularSynth). Their LV2 ports are in fomp.

## Source and licence

0.3.0 (2009-04-26), the latest on the author's downloads page. GPL-2.0-or-later (every source header; COPYING is the
GPL-2 text).

## Build

- The Makefile links with a hard-coded `g++` (absent from the clang toolchain) and without `$(LDFLAGS)`: a sed
  makes it `$(CXX) $(LDFLAGS)`, with a check. No other change. No CPU flags upstream (`-O3`, no -march).
- The tarball's own ladspa.h is used (no ladspa-sdk build dependency).
- Upstream's install target copies blvco.so also as `vco_sawpulse.so`, the file name of an older release, so old
  sessions find it. Installed twice, hosts scanning /usr/lib/ladspa would list each plugin twice under the same
  unique ids; LADSPA hosts find plugins by id and label, not by file name, so only blvco.so is installed.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; through ffmpeg's ladspa filter, with silent modulation
  inputs, Pulse-VCO and Saw-VCO produce sound.

## AppStream add-on (files/org.fenriros.ladspa.VCO.metainfo.xml)

Extends the hosts that load LADSPA plugins: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 4
loads no LADSPA).

## History (newest first)

- 0.3.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
