# swh-lv2

Steve Harris' LV2 port of his SWH LADSPA plugin suite: 94 bundles in /usr/lib/lv2 (`<name>-swh.lv2`, URIs
`http://plugin.org.uk/swh-plugins/...`), among them plate and GVerb reverbs, delays (tape, LCR, delayorama,
reverse), flangers, choruses and phasers, multiband and DJ EQs, SC1-SC4 compressors, lookahead and hard limiters,
the FFT pitch shifter (pitchScaleHQ) and multiband EQ (mbeq), valve, tape and diode saturation, the Bode frequency
shifter, the karaoke vocal remover, decimators, and ring modulators. The LADSPA suite (swh-plugins) is its own item
(batch 7 of docs/audio-plugins.md); the two install to different directories and can be installed together.

## Source

Tag v1.0.16 (2016-01-04) of github.com/swh/lv2, the latest; unmaintained since. Each plugin is a plugin.xml from
which xsltproc generates its C source, manifest.ttl and plugin.ttl at build time (hence libxslt in hostdeps).

## Licence

README: "licensed under the GNU GPL version 3" (COPYING is the GPL-3 text), with no "or later": GPL-3.0-only.
Several shared files (util/blo.c, util/iir.c, gverb/) carry GPL-2.0-or-later headers, which GPL-3 can include:
`GPL-3.0-only AND GPL-2.0-or-later`. The plugins' doap:license is the unversioned GPL. docs/audio-plugins.md had
"GPL-3.0 (unverified)".

## Build

- Upstream's Makefile, with %make's CC and our CFLAGS/LDFLAGS (which it appends to its own). No source change.
- `all` builds util/*.o and gverb/*.o before the plugins that link them only in a serial make; the build makes
  those two targets first, then the rest, so a parallel make cannot link a plugin before its objects exist.
- Upstream's flags: `-O3 -fomit-frame-pointer -fstrength-reduce -funroll-loops`; clang ignores -fstrength-reduce
  with a warning. No CPU flags on Linux (`-msse` only in the Darwin branch).
- Upstream's Makefile leaves out five plugin directories (debug, gsm, imp, notch_iir, step_muxer); kept so.
- `install-system` with INSTALL_DIR set installs each bundle (the `plugin-Linux.so` the manifests name, and the
  .ttl files).
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): builds with clang -march=x86-64 and
  `-Wl,--no-undefined` against the repository's lv2 and fftw headers (only unused-variable and similar warnings),
  94 plugins; ffmpeg's lv2 filter runs plate and mbeq over a sine, and pitchScaleHQ at mult=2 turns a 220 Hz sine
  into 440 Hz (440 upward zero crossings in a second).

## AppStream add-on (files/org.fenriros.lv2.swh.metainfo.xml)

Extends the LV2 hosts: `ardour9`, `carla`, `lmms`, `org.zrythm.Zrythm` (Gjallar), `org.audacityteam.Audacity`
(Audacity 4) and `org.audacityteam.Audacity3`.

## History (newest first)

- 1.0.16 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
