# tap-plugins

TAP, Tom's Audio Processing plugins (Tom Szilagyi): 19 LADSPA libraries in /usr/lib/ladspa: Reverberator (with
presets), Equalizer and Equalizer/BW, Dynamics (mono and stereo), Scaling Limiter, DeEsser, Stereo Echo, Fractal
Doubler, Chorus/Flanger, AutoPanner, Tremolo, Vibrato, Pitch Shifter, Reflector, Rotary Speaker, Sigmoid Booster,
TubeWarmth, Pink/Fractal Noise. The RDF files (/usr/share/ladspa/rdf) carry the port hints and reverb presets for
hosts with lrdf (Ardour).

MOD's LV2 port (tap-lv2) is a separate recipe.

## Source: Debian's copy (opted in by the maintainer, 2027-01-01)

1.0.0 (2017-11-16), the last release. Upstream is gone: the GitHub repository (github.com/tomszilagyi/tap-plugins,
which Debian's watch file still names) answers 404, the SourceForge project has no files, and the author's own git
(https://git.hq.sig7.se/tap-plugins.git, linked from the homepage) has a master branch and no tags. The source is
Debian's orig tarball, tap-plugins_1.0.0.orig.tar.gz from deb.debian.org (Debian's copy of the 1.0.0 release),
pinned by sha256. The maintainer opted in Debian tarballs for packages whose upstream is gone (2027-01-01, "opt in
the Debian tarballs").

Debian's one patch, 01-pass_flags.patch (CFLAGS/LDFLAGS with += so dpkg's flags reach the build), is not applied:
the recipe gives the flags on make's command line instead.

## Build choices

- As autotalent (same Makefile style): CC, CFLAGS and LDFLAGS on the command line replace upstream's. CFLAGS: ours
  plus -I. -Wall -c -fPIC -DPIC and upstream's -ffast-math -funroll-loops -fomit-frame-pointer; not -O3, not
  -fstrength-reduce (a GCC flag clang ignores with a warning). LDFLAGS: ours plus upstream's
  `-nostartfiles -shared -Wl,-Bsymbolic -lc -lm -lrt` (the plugins define `_init`/`_fini`; musl's librt is an
  empty archive, kept as upstream wrote it).
- The tarball's ladspa.h (LADSPA 1.1) is used, as the Makefile's rule wants. No source changes, no CPU flags.
- Checked on the maintainer's machine (2027-01-01, musl, clang 23; not a dkbuild build): the recipe's scripts
  build the 19 plugins without a warning, linked with `-Wl,--no-undefined`; ffmpeg's ladspa filter lists them all;
  TAP Pitch Shifter at +12 semitones turns a 220 Hz sine into 436 Hz (zero crossings), at +7 into 328 Hz; the
  reverb runs (max -20.6 dB).

## Licences

GPL-2.0-or-later (COPYING, the sources); ladspa.h: LGPL-2.1-or-later.

## AppStream add-on (files/org.fenriros.ladspa.TAP.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity 3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar
(LV2/VST3/CLAP), not EasyEffects (it loads only DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 1.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, from Debian's orig tarball (opted in).
  Not built.
