# whysynth

WhySynth (Sean Bolton): a versatile DSSI soft synth: four oscillators per voice (minBLEP analogue waveforms,
wavetables, asynchronous granular, FM and waveshaping, noise, PADsynth), two filters, envelopes and LFOs, and
effects (reverbs, delay). Built here: the plugin `/usr/lib/dssi/whysynth.so`, its GTK 2 editor
`/usr/lib/dssi/whysynth/WhySynth_gtk` (where DSSI hosts look for a plugin's GUI), and the patch banks in
`/usr/share/whysynth`.

## Source

Release 20170701 (tag `20170701`), the latest; the project is unmaintained. The release tarball from GitHub
(configure generated with libtool 2.4.6, so no autoreconf). The inventory names github.com/theabolton/whysynth; the
README's home is github.com/smbolton/whysynth, the same repository under the author's other account.

## Decisions

- The GTK 2 editor is built (configure builds it when it finds GTK+ 2.24; the setup checks that it did). Debian
  builds without it (it dropped GTK 2); gtk+2 is packaged here.
- PADsynth uses single-precision FFTW (`fftw3f`, in fftw-devel).
- configure adds `-O2 -funroll-loops -ffast-math` for GCC-like compilers; no CPU flags.
- No source changes. Debian's one patch removes the GTK 2 autoconf macro (they autoreconf without GTK 2).
- `--enable-developer` (developer-only functions) is not used: it is not a user feature.
- Upstream's icon install is commented out in Makefile.am; a DSSI plugin has no desktop entry, so no icon is
  installed.
- The DSSI plugin is a module (dlopen), so there is no library and no -static.

## Default audio

A plugin only: its audio goes wherever its host sends it.

## AppStream add-on (files/org.fenriros.plugins.whysynth.metainfo.xml)

Extends the hosts that load DSSI plugins: `carla`, `lmms` (through its Carla instruments), `org.rncbc.qtractor`,
`com.rosegardenmusic.rosegarden` and `io.github.muse_sequencer.Muse`. Not `ardour9` or `org.zrythm.Zrythm`: no DSSI.

## Checked

Every C file of the plugin (with `-DY_PLUGIN`) and of the GUI (with `-DY_GUI`, as Makefile.am builds them) passes
`clang -fsyntax-only -march=x86-64` (clang 23) against the repository's gtk+2, glib, alsa-lib, liblo and fftw headers
and dssi 1.1.1's `dssi.h`: no errors, no implicit declarations or pointer-type warnings.
The plugin was also compiled and linked on the host from its source list, and a small dlopen test loaded it, read
its descriptor and instantiated it at 44100 Hz. Not checked: configure, linking the GUI, running it under a host.

## Licences

- WhySynth: GPL-2.0-or-later (COPYING).
- The patch banks in /usr/share/whysynth: dedicated to the public domain by their authors (extra/COPYING-patches,
  installed beside COPYING).

## History (newest first)

- 20170701 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
