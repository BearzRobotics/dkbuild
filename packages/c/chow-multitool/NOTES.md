# chow-multitool

ChowDSP's ChowMultiTool (Jatin Chowdhury and contributors): one plugin with several small tools, one active at a
time: a parametric EQ (with a "draw" mode), a band splitter (2, 3 or 4 bands), a brickwall filter, state-variable filters,
an analogue-style EQ (wave digital filters), a waveshaper (with a math-expression and a free-draw mode) and a
signal generator (sine, saw, square, noise). JUCE 7, CMake, chowdsp_utils, chowdsp_wdf, Eigen, LBFGSpp, exprtk.
Built here: LV2 (/usr/lib/lv2/ChowMultiTool.lv2, URI https://github.com/Chowdhury-DSP/ChowMultiTool), VST3
(/usr/lib/vst3/ChowMultiTool.vst3), CLAP (/usr/lib/clap/ChowMultiTool.clap, id org.chowdsp.ChowMultiTool) and the
standalone program /usr/bin/ChowMultiTool with a desktop entry the recipe adds.

## Source

v1.1.0 (2024-02-13) is the latest release; its GitHub assets are installers, so the tag's archive is used, with its
git submodules at the commits the tag records, each a `source` entry with its sha256: JUCE 69795dc8 (JUCE's tag
7.0.5), chowdsp_utils eda89317 (2.1.0 development tree), chowdsp_wdf 36b57755, clap-juce-extensions e72d59a8 with its
clap df8f16c6 and clap-helpers 7b53a685. Left out: modules/melatonin_inspector (a UI debugging tool, only with
CHOWMULTITOOL_BUILD_UI_INSPECTOR, off). modules/LBFGSpp and modules/exprtk are plain files in the tag.

**Eigen is the system's** (eigen 5.0.1) instead of the submodule (Eigen at a 2023 development commit, 3.4.90, from
GitLab): the plugin (src/pch.h) and LBFGSpp include Eigen/Core only and use VectorXf and Index; Eigen's CMake package
gives the target the build links, Eigen3::Eigen. One sed (`add_subdirectory(eigen)` → `find_package(Eigen3 REQUIRED
NO_MODULE)`) and a grep. Should Eigen 5 break LBFGSpp, the alternative is the submodule's archive
(https://gitlab.com/libeigen/eigen/-/archive/3147391d946bb4b6c68edd901f2add6ac1f31f8c/eigen-3147391d946bb4b6c68edd901f2add6ac1f31f8c.tar.gz,
sha256 0c8c490764f9c2a793133491adca0cd073b73e0bde965c68cbe58d91b5ed4261, checked on 2027-01-02).

chowdsp_utils carries header-only copies of other libraries inside its modules (spdlog, nlohmann/json, xsimd, gcem,
Boost.PFR, magic_enum, nameof, moodycamel's queues, span-lite); the build takes them from there, with no switch for
the system's copies. Nothing is downloaded at build time (the CPM calls in chowdsp_wdf and clap-helpers are for their
own tests, or when CLAP is not already a target).

## Build choices

- **clang and chowdsp_utils**: Rectangle::removeFromTop/removeFromLeft (chowdsp_GraphicsHelpers.h) read `r.h` and
  `r.w`, members the struct does not have (it has height and width). Older clang let it pass in a template nothing
  instantiates; current clang (23 here) looks names of the current instantiation up at once and stops. One sed to the
  intended names, with a grep (found by compiling the sources with the host's clang, -fsyntax-only).
- **musl/libc++ (JUCE 7.0.5)**: the changes the proteus and vaporizer2 recipes make: `<execinfo.h>` only where it
  exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of glibc-only nl_langinfo keys,
  the unused AudioPluginInstance template constructor that clang 19+ rejects removed, `-include type_traits`
  (std::alignment_of_v in juce_AudioSampleBuffer.h). Each sed is followed by a grep that fails if it did not apply.
- **CMAKE_POLICY_VERSION_MINIMUM=3.5**: modules/LBFGSpp asks for CMake 3.3, which CMake 4 refuses.
- **CPU**: no flags upstream; Eigen and chowdsp's xsimd follow the compiler's target (SSE2 at -march=x86-64).
- **Formats**: upstream's Linux list (VST3, Standalone, LV2) plus CLAP (CHOWMULTITOOL_BUILD_CLAP, on by default). AU
  is macOS only; VST2 and AAX need Steinberg's and Avid's SDKs, which are not present.
- No network code in the plugin (no update check); the menu's GitHub link opens the browser only when clicked.
- No test suite upstream (its CI runs pluginval on Windows and macOS only): `!check`.
- No install rules for the plugin upstream (the only ones are LBFGSpp's, for its headers): the recipe copies the LV2
  bundle, VST3 bundle, CLAP file and the standalone. Icon: res/gui_assets/logo.svg as
  hicolor/scalable/apps/chow-multitool.svg.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. JUCE 7.0.5 lists the ALSA device type first (ALSA, then JACK; upstream sets
JUCE_JACK=1) and ALSA's "default" device first (juce_linux_ALSA.cpp), i.e. PipeWire's default source and sink; JACK
(PipeWire's libjack, pipewire-libs) is the other choice in the settings. As an effect with an input, JUCE starts with
the input muted ("Mute audio input", against feedback through speakers): the user unticks it once; the signal
generator plays to the output at once. No change. Not tested on a running system.

## Licences

ChowMultiTool: GPL-3.0 (LICENSE; no "or later" in the sources: GPL-3.0-only). JUCE 7: GPL-3.0 (its open-source
option; juce_core, juce_events, juce_audio_basics and juce_audio_devices are ISC), with the VST3 SDK (GPL-3.0
option), LV2 headers (ISC), zlib (Zlib), libpng (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
chowdsp_utils: per module, BSD-3-Clause or GPL-3.0 (LICENSE.md); its bundled libraries: spdlog, fmt, nlohmann/json,
magic_enum, nameof (MIT), xsimd (BSD-3-Clause), gcem (Apache-2.0), Boost.PFR and span-lite (BSL-1.0), moodycamel
(BSD-2-Clause). chowdsp_wdf: BSD-3-Clause. clap, clap-helpers, clap-juce-extensions, LBFGSpp, exprtk: MIT. Eigen
(the system's, headers only, not shipped): MPL-2.0. Licence files are in /usr/share/licenses/chow-multitool/.

## Add-on

files/org.fenriros.plugins.ChowMultiTool.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm. The desktop file (chow-multitool.desktop)
has Keywords=equalizer;EQ;filter;crossover;band splitter;brickwall;waveshaper;distortion;signal generator;tone
generator;oscillator;ChowDSP;.

## History (newest first)

- 1.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
