# blop-lv2

David Robillard's LV2 port of Mike Rawes' BLOP (Bandlimited LADSPA Oscillator Plugins) 0.2.8: one bundle
/usr/lib/lv2/blop.lv2 (URIs `http://drobilla.net/plugins/blop/...`) with band-limited sawtooth, square, triangle,
pulse and hard-synced pulse/square oscillators, ADSR and DAHDSR envelopes, a 4-pole resonant lowpass, 16/32/64-step
sequencers, 20/50/100-step quantisers, a frequency tracker, amp, FM, sum/product/ratio/difference, random, branch and
interpolator. Its ports are morphable between control and audio (CV) rate, so one plugin replaces BLOP's several
variants. For modular hosts (Carla's patchbay, Ardour).

The LADSPA original, blop 0.2.8, is its own item (batch 7 of docs/audio-plugins.md).

## Source and licence

1.0.4 (2022-08-13), the latest release on download.drobilla.net. GPL-3.0-or-later: every source header says "either
version 3 of the License, or (at your option) any later version", COPYING is the GPL-3 text and the bundle's
doap:license is gpl-3.0. (docs/audio-plugins.md said GPL-3.0-only; the headers say or-later.) The Meson files are
CC0-1.0 OR MIT.

## Build

- Meson; `-Dtests=disabled`: the only test is autoship's check of the release metadata, which needs autoship (not
  packaged). No source change, no CPU flags upstream.
- The build compiles and runs `wavegen`, a native helper that computes the band-limited wavetables
  (sawtooth_data.so, square_data.so, parabola_data.so) for the `rate` option's sample rate, 48000 by default;
  the oscillators use them at any rate. Kept at the default.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): builds with clang -march=x86-64 and
  `-Wl,--no-undefined` against the repository's lv2 headers without a warning; ffmpeg runs the sawtooth oscillator
  as a source (-0.2 dB peak) and amp over a sine. lp4pole at its default controls gives near silence on a 220 Hz
  sine, so it is not the test.

## AppStream add-on (files/org.fenriros.lv2.blop.metainfo.xml)

Extends the LV2 hosts: `ardour9`, `carla`, `lmms`, `org.zrythm.Zrythm` (Gjallar), `org.audacityteam.Audacity`
(Audacity 4) and `org.audacityteam.Audacity3`.

## History (newest first)

- 1.0.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
