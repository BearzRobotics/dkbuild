# caps-plugins

CAPS, the C* Audio Plugin Suite (Tim Goetze): one LADSPA library, /usr/lib/ladspa/caps.so, with 28 plugins:
guitar amplifier (AmpVTS) and tone stack, loudspeaker cabinets (CabinetIII, CabinetIV), compressors (Compress,
CompressX2), Noisegate, Saturate, Spice, equalizers (Eq10, Eq10X2, Eq4p, EqFA4p), ChorusI, PhaserII, AutoFilter,
Plate and PlateX2 reverbs, Scape, Wider/Narrower, and generators (Sin, White, Fractal, Click metronome, CEO).
The RDF file (/usr/share/ladspa/rdf/caps.rdf) describes port groups and presets for hosts that read it with lrdf.

Named caps-plugins, as in Debian and Arch: "caps" alone is too generic. MOD's LV2 port (caps-lv2) is a
separate recipe.

## Source

0.9.26 (2018-10-18), the last release; the author's site (quitte.de) answers only http, the sha256 pins the file.

## Build choices

- Upstream's configure.py is not run: all it does is add -msse (and -msse3 when the build machine has SSSE3) to a
  defines.make. x86-64 includes SSE2 and clang does float maths with it; -msse3 would raise the CPU floor.
- The Makefile compiles with $(CC) (g++ upstream): CC is clang++. CFLAGS come from the environment (the Makefile
  adds to them): our C++ flags plus -std=gnu++14, since dsp/*.h use `register`, which C++17 (clang's default)
  rejects. OPTS keep upstream's -ffast-math -funroll-loops -fPIC, not -O3. LDFLAGS come from the environment.
- Only the `caps.so` target is built: `all` also runs ctags, and `install` runs strip itself.
- Two source changes, in setup (each with a check):
  - basics.h uses glibc's internal `__int8_t` ... `__uint64_t`: changed to the `<stdint.h>` names, and
    `<stdint.h>` included (musl has no `__intN_t`).
  - dsp/v4f.h, dsp/v4f_IIR2.h pass `__builtin_sinf`/`__builtin_cosf` as a template argument, which clang refuses
    ("builtin functions must be directly called"): the library sinf/cosf instead.
- Checked on the maintainer's machine (2027-01-01, musl, clang 23, libc++; not a dkbuild build): the recipe's
  setup and build scripts compile caps.so with `-Wl,--no-undefined`; ffmpeg's ladspa filter lists its 28 plugins
  and Plate turns a mono sine into two channels with sound (max -18.5 dB).

## Licences

GPL-3.0-or-later (the code, COPYING); ladspa.h in the tarball (used by the build): LGPL-2.1-or-later.

## AppStream add-on (files/org.fenriros.ladspa.CAPS.metainfo.xml)

Extends the hosts that load LADSPA effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` and
`org.audacityteam.Audacity3` (Audacity
3; Audacity 4 loads LV2, VST3 and Nyquist only). Not Gjallar (LV2/VST3/CLAP), not EasyEffects (it loads only
DeepFilterNet's LADSPA plugin, by name).

## History (newest first)

- 0.9.26 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
