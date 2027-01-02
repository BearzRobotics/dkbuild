# pvoc

pvoc (Tim Goetze, after Richard Dobson's C++ adaptation of the CARL phase vocoder): /usr/lib/ladspa/pvoc.so with
three LADSPA plugins, Transpose (phase-vocoder pitch shift, -24..+24 semitones), Exaggerate and Accumulate
(spectral effects by Trevor Wishart and Richard Dobson), and `/usr/bin/stretch`, which time-stretches a sound
file (libsndfile formats, or raw 16-bit on stdin/stdout) without changing its pitch; manual stretch(1).

`stretch` keeps upstream's name: no other package in the tree installs /usr/bin/stretch (checked 2027-01-01).

## Source

0.1.12 (2008-01-15), the last release; unmaintained since. The author's site (quitte.de) answers only http; the
sha256 pins the file.

## Build choices

- No configure; the Makefile compiles with $(CC) (g++ upstream): CC is clang++. OPTS are our C++ flags plus
  upstream's -ffast-math -funroll-loops -Wall -fPIC (not -O6). fftw3f and sndfile come from pkg-config, as upstream.
- The link rules use PLUGLDOPTS/UTILLDOPTS and no LDFLAGS: they are given with our LDFLAGS added. The plugin keeps
  upstream's -nostartfiles: interface.cc defines `_init`/`_fini` (run by the loader as DT_INIT/DT_FINI).
- Only the `pvoc.so` and `stretch` targets (`all` also runs ctags, `install` strips and installs to /usr/local).
- One source change, in setup with a check: basics.h uses glibc's internal `__int8_t` ... `__uint64_t`, changed to
  the `<stdint.h>` names, and `<stdint.h>` included (musl has no `__intN_t`).
- Checked on the maintainer's machine (2027-01-01, musl, clang 23, libc++, fftw and libsndfile from repo/; not a
  dkbuild build): the recipe's scripts build and install it; through ffmpeg's ladspa filter Transpose at +12 turns a
  220 Hz sine into 440 Hz, at +7 into 330 Hz; `stretch -t 2` makes a 1 s sine 1.96 s long at the same 220 Hz.

## Licences

GPL-2.0-or-later (COPYING, the source headers; the CARL code is "Copyright Regents of the University of
California", under the same GPL notice). ladspa.h in the tarball (used by the build): LGPL-2.1-or-later.

## AppStream add-on (files/org.fenriros.ladspa.PVOC.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity 3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar
(LV2/VST3/CLAP), not EasyEffects (it loads only DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 0.1.12 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
