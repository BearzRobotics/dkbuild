# cardinal

DISTRHO's Cardinal: VCV Rack (Rack 2's engine and UI) made into a self-contained audio plugin, with 85 bundled
module collections (Fundamental, Befaco, Bogaudio, Surge XT, Valley, Audible Instruments, ...) and its own host
modules (audio/MIDI/CV/parameters, an audio file player, Carla and Ildaeil plugin hosts, AIDA-X, a text editor).
It loads no external modules and never connects to VCV's library. DPF, GNU make.

Built here (upstream's `make` and `make install`):

- LV2: Cardinal (8 audio + 10 CV in/out), CardinalFX (2 in/2 out), CardinalSynth (2 out), CardinalMini (a small
  module set), in /usr/lib/lv2.
- VST3: Cardinal, CardinalFX, CardinalSynth (/usr/lib/vst3).
- CLAP: /usr/lib/clap/Cardinal.clap/ with Cardinal, CardinalFX, CardinalSynth.
- VST2: /usr/lib/vst/Cardinal.vst/ with CardinalFX and CardinalSynth (the main variant has CV ports, which VST2
  cannot carry). Built from DPF's own VST2 interface (Xaymar's vst2sdk, BSD-3-Clause), not Steinberg's SDK.
- Programs: `Cardinal` (JACK client, the main variant with CV ports), `CardinalNative` (native audio, see below),
  `CardinalMini` (JACK).
- Resources (panels, fonts, presets, samples of all modules): /usr/share/cardinal, shared by every format.

## Source

Release 26.02 (2026-02-28), the latest. The asset `cardinal+deps-26.02.tar.xz` (520 MB, 1.4 GB unpacked) is the
release source with all git submodules plus the third-party sources VCV Rack's dep Makefile would download (jansson,
libarchive, libsamplerate, zstd in src/Rack/dep). Nothing is downloaded at build time:

- with SYSDEPS=true the root Makefile builds only `deps/` targets quickjs and surge (and aubio when fftw3f is
  there), all from the tree; Rack's dep Makefile (the one with `wget`) is not run;
- Surge's CMake (deps/Makefile, surge-common only) reaches CPM only for sst-effects/sst-filters tests, which are off;
  its versiontools.cmake finds no git and uses placeholders (a warning, not an error);
- QuickJS's unicode_download.sh is a maintainer script, not part of the build; carla/cmake's FetchContent belongs to
  Carla's CMake build, which Cardinal does not use (it builds Carla's `static-plugin` make target);
- dpf's Makefile.base.mk `curl` line is the MOD device "publish" target, not built.

## Build choices

- **SYSDEPS=true** (upstream's documented packaging option): the system's jansson, libarchive, libsamplerate and
  speexdsp instead of Rack's bundled copies (jansson 2.12, libarchive 3.4.3, libsamplerate 0.1.9, zstd 1.4.5 from
  2019-2020), which Rack's dep.mk would also compile with `-march=nehalem`. QuickJS (AriaModules), aubio (deps/aubio,
  a subset for pitch detection) and Surge's surge-common are still built from the tree, as upstream always does.
- **CPU (x86-64 baseline)**. DPF's -O3 -mtune=generic -msse -msse2 -mfpmath=sse are dropped by NOOPT=true; the
  bundled Carla's -mtune=generic -msse -msse2 -mfpmath=sse are all in the baseline. Cardinal's own
  Makefile.base.mk adds `-msse -msse2 -msse3` to every file on x86: SSE3 is not in the baseline. The recipe drops
  -msse3, and changes include/simd-compat/simd-compat.h, which declares SSE3 "native" for SIMDe on every SSE2 x86,
  to say so only with `__SSE3__`; Cardinal already emulates SSSE3, SSE4.1/4.2, AVX and newer through SIMDe
  (simd-compat's headers), and now SSE3 the same way. Eigen (ChowDSP, AIDA-X) and xsimd choose their paths from
  `__SSE3__` and fall back to SSE2.
  Checked on 2027-01-01 on this machine with clang and `-march=x86-64 -msse -msse2` and Cardinal's include flags:
  RebelTech's Tonic.cpp (calls `_mm_hadd_ps`) fails to compile without the simd-compat change ("always_inline
  function '_mm_hadd_ps' requires target feature 'sse3'") and compiles with it, its object containing no
  haddps/pshufb/roundps/blendvps/ptest/ymm instructions; with -msse3 it uses haddps natively as before.
  Sweep (2027-01-01, same flags, `-march=x86-64 -msse -msse2`, with the recipe's changes): the 215 module
  sources that use SSE intrinsics or Rack's simd types were compiled to objects; 153 compiled, none contains an
  instruction beyond SSE2 (no SSE3/SSSE3/SSE4 mnemonics, no ymm registers); the other 62 could not be compiled by the
  sweep for lack of per-collection include paths (xsimd, Gamma, Valley's headers, Surge), not for CPU reasons.
  Rack's compile.mk and dep.mk (`-march=nehalem`) are not used by Cardinal's build (it compiles the plugins from
  plugins/Makefile; deps/Makefile passes its own flags). DHE-Modules' `-march=nocona` is in its unit-test Makefile,
  not built.
- **musl**: Rack's src/system.cpp includes <execinfo.h> for getStackTrace() (crash reports); musl has none. The
  recipe includes it only where it exists and returns an empty trace otherwise (the same as Cardinal's own
  linux-compat stub does for Haiku/WebAssembly; that stub is not used because it also redefines pthread calls musl
  has). Checked: system.cpp compiles on this machine after the change, and stops at execinfo.h before it. The
  bundled Carla's water File.cpp already uses `stat64` only with __GLIBC__; its ysfx uses fts(3): musl-fts, -lfts in
  LDFLAGS (as the carla recipe). Carla's `-fno-gnu-unique` is GCC-only: commented out (as the carla recipe).
- **libc++**: a syntax sweep of all 1820 module sources (clang, libc++, `-std=gnu++17`, same include flags;
  2027-01-01) found five places that rely on libstdc++ including headers on the way, each fixed with a sed in setup:
  `rand()` without <cstdlib> (PinkTrombone util.h, CatroModulo CM_helpers.cpp), `std::atof` without <cstdlib>
  (Sapphire sapphire_calcparser.hpp), `std::ceil` without <cmath> (EnigmaCurry scale.hpp), and MindMeld's
  `std::abs<T>(x)`, ambiguous with libc++'s templated integer overloads (Shape.hpp; plain std::abs). Each was checked
  to fail before and compile after. 1370 of 1632 non-SIMD files passed; the rest failed only on include paths the
  sweep lacked (224 "file not found"), on files Cardinal's plugins/Makefile leaves out (Befaco MidiThing, Bidoo ANTN,
  ZZC WavetablePlayer, unless.cpp, stoermelder's Midi* and AudioInterface64, templates and old copies), or on
  `std::random_shuffle`, which only the sweep's C++17 lacks (those collections compile with DPF's -std=gnu++11).
  Cardinal's own modules (plugins/Cardinal), src/ and the bundled Carla were not swept; the first build will show
  anything left.
- **PREFIX=/usr at build time** as upstream requires (the plugins look for /usr/share/cardinal).
- **No LTO** (WITH_LTO unset, upstream's default).
- The Carla and Ildaeil modules host plugins inside Cardinal; to scan and bridge plugins they use the system's Carla
  tools in /usr/lib/carla and /usr/share/carla/resources when those exist (plugins/Cardinal/src/Carla.cpp,
  Ildaeil.cpp). `carla` is not a rundep (it pulls Python and PyQt5); with the carla package installed they work
  fully. Maintainer's call if it should be a rundep.

## Default audio input and output (standalone programs)

- **CardinalNative** (desktop entry "Cardinal"): built with DPF's FORCE_NATIVE_AUDIO_FALLBACK (src/Makefile.cardinal.mk),
  so it never uses JACK; it uses RtAudio 5.1.0 with the PulseAudio API when libpulse-simple is found at build time
  (libpulse-devel is a builddep; ALSA otherwise). RtAudioBridge opens getDefaultInputDevice()/
  getDefaultOutputDevice(); RtAudio's PulseAudio API has one device whose stream goes to the server's default sink
  and source. With PipeWire's pulse server that is the desktop's default output and input: no change needed. It has
  2 audio ins/outs and no CV ports.
- **Cardinal** (desktop entry "Cardinal (JACK)"): the main variant, built with SKIP_NATIVE_AUDIO_FALLBACK (JACK only,
  because of its CV ports). It opens PipeWire's libjack with dlopen and makes no connections itself (DPF's
  DistrhoPluginJACK.cpp has no auto-connect; Cardinal adds none): connect it with a patchbay (qpwgraph), or whatever
  PipeWire's JACK configuration does. Changing that would mean patching DPF; not done.
- CardinalMini: JACK like Cardinal; no desktop entry (a cut-down variant mostly for embedded use).
- Inside a host (Ardour, Carla, LMMS through Carla) the host routes the plugins.

## Desktop entries (files/)

Upstream ships no desktop file and no Linux icon; both are the recipe's.

- cardinal.desktop: Name=Cardinal, GenericName=Modular Synthesizer, Exec=CardinalNative (plays through the default
  device), Icon=cardinal, Categories=AudioVideo;Audio;Music;Midi;,
  Keywords=modular;synthesizer;synth;VCV;Rack;eurorack;music;plugin;.
- cardinal-jack.desktop: Name=Cardinal (JACK), Exec=Cardinal, same keywords plus jack.
- Icon: DISTRHO's icon from utils/distrho.icns (the macOS icon file, which holds PNGs; the install step extracts
  the 128, 256 and 512 px ones into hicolor with a few lines of Python; python is a hostdep of the build anyway).

## AppStream add-on (files/org.fenriros.plugins.Cardinal.metainfo.xml)

Extends `ardour9` (LV2/VST3/VST2 instruments and effects), `carla` (all formats) and `lmms` (LMMS 1.2.2 hosts LV2,
VST2 and VST3 through its Carla Rack/Patchbay instruments; the lmms recipe builds WANT_CARLA=ON). Not Audacity: the
FX variant would load there as an effect, but a modular rack inside Audacity's effect dialog is not what anyone
looks for. Keywords synthesizer, synth, plugins, modular, VCV, Rack, eurorack, effects, lv2, vst, clap, midi.

## Licences (docs/LICENSES.md, installed with the licence files of every collection)

- Code: Cardinal GPL-3.0-or-later; Rack GPL-3.0-or-later; DPF ISC; Carla GPL-2.0-or-later; the module collections
  GPL-3.0-or-later, GPL-2.0-or-later (RCM, RebelTech), MIT, BSD-3-Clause, CC0-1.0, EUPL-1.2 (Little Utils, PdArray),
  WTFPL (WhatTheRack). Cardinal's rule is that every module's code is GPLv3+-compatible and the binary as a whole is
  GPL-3.0-or-later. Bundled libraries: nanovg/nanosvg Zlib, pffft BSD-like, SIMDe MIT, QuickJS MIT, jansson etc.
  from the system.
- **Artwork (panels, components, fonts) is not all free.** From docs/LICENSES.md: VCV Rack's own Component Library
  (knobs, jacks, switches every module uses) is CC-BY-NC-4.0; CC-BY-NC-ND-4.0: Bidoo, dBiz, GrandeModular,
  ImpromptuModular, MindMeld, Orbits, unless_modules; CC-BY-NC-SA-4.0: AnimatedCircuits, LyraeModules, surgext/xt,
  ZZC; CC-BY-NC-4.0: Befaco components, ImpromptuModular's component library, Mog components, RebelTech,
  Algoritmarte's LEDSliderGreenHandle; CC-BY-NC-3.0: the Miku image (Cardinal's own); AS: CC-BY-NC-ND-4.0 panels and
  a font that may not be altered; "Custom, used and distributed with permission" (docs/LICENSE-PERMISSIONS.md):
  Audible Instruments (Mutable Instruments' panels), Befaco panels, E-Series, Arable/Parable Instruments,
  AriaModules' signature. The rest are free (CC0, CC-BY, CC-BY-SA, OFL-1.1, Apache-2.0, Bitstream-Vera, UFL-1.0,
  GPL, MIT, ...). The two unclear items ("???" BaconPlugs' beeth MIDI files, CC-BY-NC-SA-3.0 AriaModules' Arcane) are
  left out of the release tarball by upstream.
  Cardinal's README: "Even though CC-NC is problematic for packaging (some linux distributions are commercial in
  nature), Cardinal allows their use because of how prevalent they are across many Rack modules. Even the Rack
  'Component Library' ... is CC-NC licensed." Upstream offers **no switch to leave the NC artwork out**: it is
  compiled and installed with each module, and without the Component Library nothing would be drawn.
  **Maintainer's decision**: ship as upstream (as done here; FenrirOS is distributed free of charge, which the NC
  terms allow, and the earlier non-commercial opt-ins were UltraStar's song packs and Surge's Voxengo impulses), or
  not package Cardinal. The `license` field lists the NC licences and LicenseRef-Cardinal-Artwork-Permissions for the
  "used with permission" artwork.

## History (newest first)

- 26.02 r1 (2027-01-01, the user: Ardour plugins): written. Not built.

## Licence decision (2027-01-02, the maintainer)
Ship Cardinal as upstream does, with the non-commercial and permission-only artwork (listed in `license`).
`carla` is not a rundep, as upstream: Cardinal's Carla and Ildaeil modules use Carla's tools when it is installed.
