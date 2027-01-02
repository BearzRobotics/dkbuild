# rev-plugins

Fons Adriaensen's REV-plugins: the reverb of zita-rev1 as LADSPA plugins, in /usr/lib/ladspa/zita-reverbs.so:
`zita-reverb` (stereo in, stereo out, with a dry/wet mix) and `zita-rev-amb` (stereo in, first-order Ambisonic
B-format out, wet only: a send/return reverb). Controls: pre-delay, crossover, RT60 low and mid, damping, two
parametric filters on the wet signal, and mix (or the XYZ gain of the Ambisonic one). The older greverb-based plugin
of this set is packaged separately as g2reverb (upstream split it out in 0.7.1).

## Source

0.8.1 (2022-06-28, README), the latest on the author's downloads page. The tarball is `REV-plugins-0.8.1.tar.bz2`
with the code in `source/`.

## Licence

GPL-3.0-or-later: every source file's header says so and README's release notes for 0.8.1 say "License changed to
GPL3". The Makefile's header still has the old GPL-2.0-or-later text; the sources are the grant. The tarball has no
COPYING, so README (which carries the grant) is installed to /usr/share/licenses/rev-plugins.

## Build

- The Makefile links with `$(CXX) -shared` and no `$(LDFLAGS)`: a sed adds them (with a check), so the plugin is
  linked with the same linker and flags as every package. No other change.
- No CPU flags upstream (no -march=native in this set; `-O2` only).
- Its own copy of ladspa.h (the LADSPA 1.1 header) is used, so no ladspa-sdk build dependency.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): compiles and links with clang++
  -march=x86-64 and `-Wl,--no-undefined` without a warning; ffmpeg's ladspa filter lists both plugins, and
  zita-reverb leaves a reverb tail (-32 dB) after a 0.5 s sine has ended, where the dry signal is silent.

## AppStream add-on (files/org.fenriros.ladspa.REV.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `lmms` and `org.audacityteam.Audacity3` (Audacity 3;
Audacity 4 loads LV2, VST3 and Nyquist only). The LV2 port of these reverbs is in fomp.

## History (newest first)

- 0.8.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
