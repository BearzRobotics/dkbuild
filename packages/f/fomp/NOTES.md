# fomp

David Robillard's LV2 port of Fons Adriaensen's LADSPA plugins ("Fons Open Music Plugins"), one bundle
/usr/lib/lv2/fomp.lv2 with the URIs `http://drobilla.net/plugins/fomp/...`: the Moog ladder lowpass filters
(mvclpf1-4) and highpass (mvchpf1), phaser1 and phaser1_lfo, cs_chorus1/2 and triple_chorus (MCP-plugins),
pulse_vco, saw_vco and rec_vco (VCO-plugins), parametric1 (FIL-plugins), autowah (WAH-plugins), and reverb and
reverb_amb (zita-rev1, REV-plugins). The LADSPA originals are packaged too (mcp-plugins, vco-plugins, fil-plugins,
wah-plugins, rev-plugins); this is the set for LV2-only hosts such as Audacity 4 and Gjallar.

## Source and licence

1.2.4 (2022-08-13), the latest release on download.drobilla.net. GPL-2.0-or-later (meson.build, every source
header, the bundle's doap:license; COPYING is the GPL-2 text). Note that the LV2 reverb is the pre-0.8.1 zita code
under GPL-2.0-or-later; the LADSPA rev-plugins 0.8.1 moved to GPL-3.0-or-later.

## Build

- Meson; `-Dtests=disabled`: the only test is autoship's check of the release metadata (NEWS against meson.build),
  a lint of the tree that needs autoship, which is not packaged. No source change, no CPU flags upstream.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): builds with clang -march=x86-64 and
  `-Wl,--no-undefined` against the repository's lv2 headers without a warning; ffmpeg's lv2 filter runs autowah,
  triple_chorus and reverb over a sine (sound comes out).

## AppStream add-on (files/org.fenriros.lv2.fomp.metainfo.xml)

Extends the LV2 hosts: `ardour9`, `carla`, `lmms`, `org.zrythm.Zrythm` (Gjallar), `org.audacityteam.Audacity`
(Audacity 4) and `org.audacityteam.Audacity3`.

## History (newest first)

- 1.2.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
