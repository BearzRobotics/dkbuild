# byod

ChowDSP's BYOD ("Build Your Own Distortion", Jatin Chowdhury and contributors): a guitar effect in which the user
wires modules into a pedalboard: analogue-modelled drive circuits (Tube Screamer, Klon Centaur, Big Muff, Zen Drive,
King of Tone, MXR Distortion, ...), GuitarML neural amp and pedal captures, tone stacks (Bassman, Baxandall, ...),
cabinet impulse responses, spring reverb, delay, modulation, a tuner and utilities. JUCE 7, CMake, chowdsp_utils,
chowdsp_wdf (wave digital filters), RTNeural. Built here: LV2 (/usr/lib/lv2/BYOD.lv2, URI
https://github.com/Chowdhury-DSP/BYOD), VST3 (/usr/lib/vst3/BYOD.vst3), CLAP (/usr/lib/clap/BYOD.clap, id
org.chowdsp.byod) and the standalone program /usr/bin/BYOD with a desktop entry the recipe adds.

## Source

v1.3.0 (2024-03-16) is the latest release; its GitHub assets are installers, so the tag's archive is used, with
every git submodule at the commit the tag records, each a `source` entry with its sha256: JUCE a8ae6edd (JUCE's tag
7.0.10), RTNeural 04cb333b with its own submodule xsimd a00c81f7, chowdsp_utils b1ac3eb8 (2.2.0 development tree),
chowdsp_wdf 7a3c85e4, clap-juce-extensions f417137a (Chowdhury's fork) with its clap e292447b and clap-helpers
8626fdfb, ea_variant 3fce49cf, magic_enum 1b1194bc, math_approx 0c68d4d1, sst-cpputils 5bdc7f88. Left out:
modules/melatonin_perfetto, used only by the BYOD_PERFETTO_PROFILE profiling build (it downloads Perfetto itself).
Nothing is downloaded at build time: the CPM/FetchContent calls in chowdsp_wdf, math_approx and clap-helpers are only
for their own tests or when they are the top-level project.

chowdsp_utils carries header-only copies of other libraries inside its modules (spdlog, nlohmann/json, xsimd, gcem,
Boost.PFR, magic_enum, nameof, moodycamel's queues, span-lite); the build takes them from there, with no switch for
the system's copies.

## Build choices

- **clang and chowdsp_utils**: Rectangle::removeFromTop/removeFromLeft (chowdsp_GraphicsHelpers.h) read `r.h` and
  `r.w`, members the struct does not have (it has height and width). Older clang let it pass in a template nothing
  instantiates; current clang (23 here) looks names of the current instantiation up at once and stops. One sed to the
  intended names, with a grep (found by compiling the sources with the host's clang, -fsyntax-only).
- **Krusher on musl/libc++**: src/processors/other/krusher/krusher_fallback_impl.h (the portable implementation, the
  one Linux uses) calls alloca() and std::fill without including <alloca.h> and <algorithm>, which glibc and libstdc++
  bring in indirectly. One perl line adds both includes, with a grep.
- **spdlog's bundled fmt 9.1.0 and current clang**: chowdsp_logging bundles spdlog 1.13 with fmt 9.1.0, whose
  compile-time format string check (basic_format_string) converts the format string to a view twice and subtracts
  pointers of one from the other; clang 23 treats each evaluation of the literal as its own object and rejects that in
  a constant expression ("call to consteval function ... is not a constant expression"). One sed gives the checker the
  view it already made (str_), with a grep. The system's spdlog/fmt are not used: chowdsp_logging includes its bundled
  copy by relative path.
- **musl/libc++ (JUCE 7.0.10)**: the changes the proteus and vaporizer2 recipes make: `<execinfo.h>` only where it
  exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of glibc-only nl_langinfo keys,
  the unused AudioPluginInstance template constructor that clang 19+ rejects removed, `-include type_traits`
  (std::alignment_of_v in juce_AudioSampleBuffer.h). Each sed is followed by a grep that fails if it did not apply.
- **CPU**: no flags for the plugin. BYOD compiles processors/drive/neural_utils/RNNAccelerated.cpp twice, plainly and
  with `-mavx -mfma`, and uses the AVX copy only when `juce::SystemStats::hasAVX() && hasFMA3()` at run time: a
  run-time dispatch, so the AVX copy stays. xsimd elsewhere follows the compiler's target (SSE2 at -march=x86-64).
  Upstream's Release flags add `-Ofast` (modules/cmake/ConfigFlags.cmake): left as upstream.
- **Formats**: upstream's Linux list (VST3, Standalone, LV2) plus CLAP (BYOD_BUILD_CLAP, on by default). AU is
  macOS only; VST2 and AAX need Steinberg's and Avid's SDKs, which are not present.
- **Preset server**: BYOD_BUILD_PRESET_SERVER stays off (upstream's default), so the plugin has no account on
  upstream's preset-sharing server and makes no network requests of its own. The menu's links (GitHub page,
  GuitarML's tone library) open the browser only when clicked.
- **Headless program and tests**: BUILD_RELEASE stays off (upstream's default), so build/BYOD, the headless test
  program, is built too; `check` runs its JUCE unit tests (`--unit-tests --all`), as upstream's Linux CI does, with a
  throwaway HOME. It is not installed.
- No install rules upstream (its installers/ copy the artefacts): the recipe copies the LV2 bundle, VST3 bundle, CLAP
  file and the standalone. Icon: res/logo.svg as hicolor/scalable/apps/byod.svg.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. JUCE 7.0.10 lists the ALSA device type first (juce_AudioDeviceManager.cpp: ALSA, then
JACK; upstream sets JUCE_JACK=1) and ALSA's "default" device first (juce_ALSA_linux.cpp: "make sure the default device
is listed first"), i.e. PipeWire's default source and sink; JACK (PipeWire's libjack, pipewire-libs) is the other
choice in the audio settings. As an effect with an input, JUCE starts with the input muted ("Mute audio input", to
avoid a feedback loop through speakers): the user unticks it once. So: default output out of the box, input after
one click. No change. Not tested on a running system.

## Licences

BYOD: GPL-3.0 (LICENSE, docs/Licensing.md; contributors sign a CLA so that upstream can also ship a BSD-licensed iOS
build, which does not concern this package; no "or later" in the sources: GPL-3.0-only). JUCE 7: GPL-3.0 (its
open-source option; juce_core, juce_events, juce_audio_basics and juce_audio_devices are ISC), with the VST3 SDK
(GPL-3.0 option), LV2 headers (ISC), zlib (Zlib), libpng (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis
(BSD-3-Clause). chowdsp_utils: per module, BSD-3-Clause or GPL-3.0 (LICENSE.md); its bundled libraries: spdlog, fmt,
nlohmann/json, magic_enum, nameof (MIT), xsimd (BSD-3-Clause), gcem (Apache-2.0), Boost.PFR and span-lite (BSL-1.0),
moodycamel (BSD-2-Clause). RTNeural, xsimd, chowdsp_wdf, math_approx: BSD-3-Clause. clap, clap-helpers,
clap-juce-extensions, magic_enum, sst-cpputils: MIT. ea_variant: BSL-1.0. The amp IRs and GuitarML models in res/ are
part of the GPL-3.0 repository. Licence files are in /usr/share/licenses/byod/.

## Add-on

files/org.fenriros.plugins.BYOD.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm (hosts that load LV2/VST3/CLAP effects).
The desktop file (byod.desktop) has Keywords=guitar;distortion;overdrive;fuzz;pedal;pedalboard;amp;amplifier;
effects;neural;ChowDSP;.

## History (newest first)

- 1.3.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
