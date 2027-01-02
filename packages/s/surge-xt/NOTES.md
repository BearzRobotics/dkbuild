# surge-xt

Surge XT (the Surge Synth Team): a hybrid synthesizer (subtractive, wavetable, FM, physical-modelling oscillators;
filters, modulation, MPE, microtuning, Lua formula modulators) and Surge XT Effects (its effects rack as a plugin of
its own). JUCE 8 (bundled), CMake. Built here: the two standalone programs ("Surge XT", "Surge XT Effects"), the LV2,
VST3 and CLAP plugins of both, surge-xt-cli (a headless player), and the test runner (check only).

## Source

Release 1.4.2 (2026-12-28, the latest; GitHub surge-synthesizer/surge, tag v1.4.2). The release's asset
surge-source-3e06b21.tar.gz is the git tree with all submodules (JUCE 8.0.18, sst-*, SIMDe 0.8.2, LuaJIT, clap,
clap-helpers, clap-juce-extensions, PEGTL, fmt, CLI11, pffft, r8brain, tuning-library, eurorack, MTS-ESP client,
SQLite 3.23.3, zstd, libpng, Catch2, ...); its sha256 matches upstream's artifact_sha256sum.txt. 437 MB; its entries
have no top directory, so $srcdir is /build. Nothing is downloaded at build time: the CPM calls in sst-filters and
clap-juce-extensions run only when those are built on their own (examples, tests); pluginval and the
surge-extra-content skins are separate targets that are not built.

The bundled libraries stay bundled (Surge links everything statically into each plugin; Arch unbundles only fmt and
libsamplerate with a patch).

## Decisions

- **SSE4.1 (the x86-64 baseline).** Upstream compiles every file with -msse4.1 on x86 and uses SSE4.1 intrinsics
  through sst-basic-blocks' SIMD_MM() macro; FastTiltNoiseFilter.h stops with #error without SSE4.1. On ARM the same
  code goes through SIMDe (bundled), which implements the SSE4.1 intrinsics in portable code. The recipe drops
  -msse4.1 and sends x86 without __SSE4_1__ down the SIMDe path (three seds, with greps: CMakeLists.txt,
  sst-basic-blocks' simd/setup.h, sst-filters' FastTiltNoiseFilter.h); SIMDe's "native aliases" are left off on that
  path, since the code uses SIMD_MM() only and the aliases would clash with <smmintrin.h>. So the packages run on
  any x86-64 CPU. Cost: the SSE4.1 operations (floor/round, blendv, ...) are emulated with SSE2, somewhat slower.
  Checked on 2027-01-01 by compiling a file that includes setup.h, simd-ops.h, sst/filters.h, FastTiltNoiseFilter.h
  and CytomicSVF.h and then <immintrin.h> with `clang++ -std=c++20 -march=x86-64`: it compiles after the seds (and
  stops at the #error before them), and its object has no roundps/blendvps. The whole build has not been tried.
  r8brain and pffft choose SSE2 themselves; LuaJIT is built with its own flags (upstream adds -mno-mmx).
- **LTO off** (ENABLE_LTO=OFF; upstream turns it on for Release): Arch's package disables it ("crashes at application
  startup"), and our flags decide optimisation.
- **-Werror off** (SURGE_SKIP_WERROR, upstream's switch): a newer clang's warnings must not fail the build.
- **LV2 on** (SURGE_BUILD_LV2=ON): upstream leaves it off only because JUCE's LV2 build "crashes in our CI pipeline"
  (src/CMakeLists.txt). JUCE's LV2 wrapper runs juce_lv2_helper at build time to write the .ttl files (it loads the
  built plugin); the install step checks that both manifest.ttl exist.
- **VST2**: not built; it needs Steinberg's withdrawn VST2 SDK, and upstream says VST2 builds may not be
  redistributed.
- **LuaJIT** is built by libs/luajitlib's Makefile, whose CC is `gcc`: a gcc → clang shim in PATH (environment),
  as ardour's recipe does.
- **Version**: no git checkout, so VERSION_GIT_INFO is written (branch release-xt/1.4.2, commit 3e06b21 from the
  archive's BUILD_VERSION), and SURGE_VERSION=1.4.2 makes it a release build.
- **Tests**: ctest runs surge-testrunner's Catch2 tests (headless) as upstream's CI does. If the golden-output tests
  differ on the SIMDe path, that is the place to look.

## Default audio input and output

The standalone programs are JUCE's StandaloneFilterWindow. JUCE lists device types in the order ALSA, JACK; ALSA
(the PCM-device type, not "ALSA HW") is the default type, and its device list puts "default" first
(juce_ALSA_linux.cpp: "make sure the default device is listed first"), for output and input. ALSA's "default" PCM is
PipeWire once pipewire's ALSA configuration is linked into /etc/alsa/conf.d (pipewire r4), so Surge plays to, and
Surge XT Effects records from, the desktop's default devices. JACK (PipeWire's libjack) is the other choice in the
audio settings. Nothing to change in the package. JUCE's standalone mutes audio input at first start ("Mute audio
input", to avoid feedback through speakers); Surge XT Effects passes sound once the user unmutes it. MIDI inputs are
chosen in the same settings dialog.

## Desktop entries (scripts/installer_linux/assets/applications, installed by the recipe)

- Surge-XT.desktop: Name=Surge XT; GenericName=Surge XT; Comment=Free Open Source Hybrid Synthesizer; no Keywords
  upstream (the recipe adds synthesizer;synth;music;midi;audio;instrument;); Categories=AudioVideo;Audio;;
  Exec="/usr/bin/Surge XT"; Icon=surge-xt.
- Surge-XT-FX.desktop: Name=Surge XT Effects; Comment=Surge XT Effects; no Keywords upstream (the recipe adds
  effects;audio;music;reverb;delay;distortion;); Categories=AudioVideo;Audio;; Icon=surge-xt-fx.
- No AppStream metainfo upstream.

## AppStream add-on (files/org.fenriros.plugins.SurgeXT.metainfo.xml)

Extends `ardour9` (Ardour loads LV2 and VST3 instruments and effects), `carla` (Carla hosts LV2, VST3 and CLAP) and
`org.audacityteam.Audacity` (Audacity loads LV2/VST3 effects: Surge XT Effects). Not LMMS: LMMS's current stable
release (1.2.2) loads no LV2, VST3 or CLAP plugins on Linux (only LADSPA and VST2 through Wine); add `lmms` if the
lmms package is a version that does. Not EasyEffects: it runs its own chain of specific plugins and does not load
arbitrary ones. Not Zrythm yet (wip/, blocked); its id would be `org.zrythm.Zrythm`.

## Content

Factory and third-party patches, wavetables, impulse responses, FX and modulator presets, skins and tuning files are
in the source (resources/data, 492 MB) and installed to /usr/share/surge-xt by upstream's CMake install rule.
Third-party packs with their own released downloads were not found: upstream's extra content
(github.com/surge-synthesizer/surge-extra-content, skins) is a git repository without releases, referenced by a
fixed commit in cmake/stage-extra-content.cmake; not packaged (releases only).

## Licences

- Surge XT: GPL-3.0-or-later (LICENSE; file headers "GPL-3.0-or-later"); sst-basic-blocks, sst-effects, sst-filters,
  sst-waveshapers: GPL-3.0; sst-cpputils, sst-plugininfra (mostly), sst-cmake: MIT.
- JUCE 8.0.18: AGPL-3.0 (upstream's open-source option; the other is JUCE's commercial licence), so the programs and
  plugins as distributed are under AGPL-3.0 as well (GPL-3.0 section 13 allows the combination). JUCE's bundled
  pieces: VST3 SDK (MIT since 2025), LV2 SDK (lilv/serd/sord/sratom: ISC), zlib (Zlib), pnglib (Libpng), sheenbidi
  (Apache-2.0).
- clap, clap-helpers, clap-juce-extensions: MIT. SIMDe: MIT. LuaJIT: MIT. PEGTL, fmt, airwindows, r8brain,
  tuning-library: MIT. CLI11: BSD-3-Clause. binn: Apache-2.0. MTS-ESP client: 0BSD (its libMTS directory holds
  ODDSound's prebuilt libraries for other systems; nothing from it is built or installed). eurorack (Mutable
  Instruments' STM32 code): MIT. pffft: the FFTPACK licence, BSD-like (LicenseRef-FFTPACK). SQLite: public domain (blessing). zstd: BSD-3-Clause
  (dual with GPL-2.0). Catch2 (BSL-1.0) is only in the test runner, not installed.
- Fonts embedded in the programs (resources/fonts): Lato, Fira Mono, Indie Flower: OFL-1.1.
- Content: GPL-3.0-or-later with the repository, except the Voxengo impulse responses
  (resources/data/impulses_3rdparty/Voxengo, license.txt: royalty-free use, redistribution only complete, unaltered
  and free of charge; recorded as LicenseRef-Voxengo-Impulses). **Maintainer's call**: that is not a free licence
  (no selling); it ships as part of upstream's release, as the non-commercial UltraStar song packs were opted in.
  If it should go, remove that directory in the install step.

## History (newest first)

- 1.4.2 r1 (2027-01-01, the user: music apps): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
