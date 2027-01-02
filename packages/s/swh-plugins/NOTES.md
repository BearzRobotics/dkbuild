# swh-plugins

Steve Harris' LADSPA plugins (plugin.org.uk, now github.com/swh/ladspa): 96 plugin libraries in /usr/lib/ladspa
(`<name>_<id>.so`): pitch scalers (pitch_scale_1193/1194, FFT-based, fftw), AM pitch shifter, Bode frequency
shifter, Plate and GVerb reverbs, multiband EQ (mbeq), DJ EQ, single/triple parametric EQs, IIR and Butterworth
filters, SC1-SC4 compressors, Dyson compressor, fast lookahead and hard limiters, gate, transient mangler,
flangers, multivoice chorus, phasers, delays (Delayorama, LCR, tape, reverse), distortions (valve, foldover,
Chebyshev, Satan maximiser), GSM simulator, vocoder, karaoke, surround encoder, matrix M/S tools, oscillators.
RDF files (/usr/share/ladspa/rdf) describe the plugins and their scale points for hosts with lrdf.

swh-lv2 (the LV2 port) is a separate recipe.

## Source

v0.4.17 (2016-11-01), the last tag of github.com/swh/ladspa; unmaintained since. configure.ac still says 0.4.15
(upstream never bumped it): the plugins do not report a version, so it shows only in configure's output.

## Build choices

- The tag's tarball has no configure and no plugin C sources: autoreconf, and makestub.pl (perl with XML::Parser)
  writes each `<name>_<id>.c` from its XML during the build.
- configure adds its own CFLAGS (-O3 -fomit-frame-pointer -fstrength-reduce -funroll-loops -ffast-math -fPIC) only
  when CFLAGS name no -march. Ours do, so it adds nothing, and the plugins fail to link: util/*.a and gsm/ are static
  helper libraries built without -fPIC. Setup adds -fPIC -DPIC plus upstream's -ffast-math -funroll-loops (not -O3,
  not -fstrength-reduce, which clang does not know).
- --enable-sse (-msse -mfpmath=sse -malign-double) and --enable-3dnow are not given: x86-64 has SSE2 and uses it for
  float maths already; 3DNow! is gone from current CPUs.
- fftw's single-precision library (fftw3f, in fftw-devel) for the FFT plugins (pitch_scale, mbeq, imp).
- No static libraries: these are dlopen modules, and configure.ac disables static (AM_DISABLE_STATIC); %configure
  does not ask for them. libtool's .la files are removed.
- No source changes.
- Checked on the maintainer's machine (2027-01-01, musl, clang 23, libc++, fftw 3.3.10 from repo/; not a dkbuild
  build): the recipe's scripts build and install the 96 plugins and 3 RDF files, linked with `-Wl,--no-undefined`;
  ffmpeg's ladspa filter runs them: Pitch Scaler at 1.5 turns a 220 Hz sine into 330 Hz (zero crossings), as does
  pitchScaleHQ. At its maximum 2.0 the output measured 526 Hz rather than 440: the test uses 1.5.

## Licences

GPL-2.0-or-later (COPYING, the plugin sources and gverb), gsm/ (TU Berlin GSM 06.10 code): TU-Berlin-2.0
(gsm/COPYRIGHT, installed beside COPYING), ladspa.h in the tree: LGPL-2.1-or-later.

## AppStream add-on (files/org.fenriros.ladspa.SWH.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity
3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar (LV2/VST3/CLAP), not EasyEffects (it loads only
DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 0.4.17 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
