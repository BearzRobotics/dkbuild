# jc303

JC303 (midilab): a bass-line synthesizer modelled on the TB-303, a JUCE/CMake port of Robin Schmidt's Open303 with
additions: a 16-step acid sequencer (from midilab's Aciduino V2), other oscillator and filter models (the "MOD"
page), an LFO/mod matrix, microtuning, and a neural overdrive (GuitarML's LSTM amp models through Chowdhury-DSP's
BYOD code, RTNeural). JUCE 8. Built here: the standalone program (/usr/bin/JC303), the LV2, VST3 and CLAP plugins,
and, for the check only, upstream's unit tests.

## Source

Release v0.14.1 (2026-11-24, the latest). Upstream's release has only binaries, and the tag has no submodules: its
CMake fetches its dependencies with FetchContent (git) at configure time. The recipe takes each at the version the
tag's CMake files pin and hands it to FetchContent as FETCHCONTENT_SOURCE_DIR_<NAME>, with
FETCHCONTENT_FULLY_DISCONNECTED=ON so that nothing else can be fetched:

| FetchContent name | pinned in | version |
|---|---|---|
| juce | CMakeLists.txt LIB_JUCE_TAG | JUCE 8.0.15 (tag archive) |
| juce-clap-extensions | LIB_CLAP_TAG | 55525c9, with its submodules clap 29ffcc2 and clap-helpers a61bcdf |
| chowdsp_utils | LIB_CHOWDSP_UTILS_TAG | ffc70ba |
| rtneural | src/dsp/guitarml-byod LIB_RTNEURAL_TAG | 04cb333, with its submodule modules/xsimd a00c81f |
| math_approx | LIB_CHOWDSP_MATH_APPROX_TAG | 0c68d4d |
| ea_variant | LIB_VARIANT_TAG | 3fce49c (eyalamirmusic/Variant) |

They are laid out in lib/ where FetchContent would put them (CMakeLists.txt forces FETCHCONTENT_BASE_DIR to lib/;
the tests read lib/math_approx-src/include). These are git commits, not releases, because upstream's release pins
them so; they are what upstream's own builds use.

## Build choices

- **RTNeural's CPM** (sed + test): RTNeural's top CMakeLists.txt includes cmake/CPM.cmake, which downloads CPM.cmake
  at configure time; only RTNeural's test suite (not built) uses it. The include goes.
- **CPU**: the overdrive's RNN code is compiled twice (RuntimeSIMDLib.cmake): once for SSE2 and once with
  `-mavx -mfma` in its own library, and GuitarMLAmp.cpp picks the AVX one at run time only if
  `juce::SystemStats::hasAVX() && hasFMA3()`. Run-time dispatch, so kept. RTNEURAL_USE_AVX stays off (RTNeural's
  default). No -march flags elsewhere. BYOD's ConfigFlags.cmake sets -Ofast for Release (upstream's choice, kept).
- **LTO**: upstream links `juce_recommended_lto_flags` (-flto). Left as upstream.
- **musl**: JUCE 8.0.15 handles it; spdlog in chowdsp_logging uses stat64 only with __GLIBC__. Checked 2027-01-02
  with `clang++ -fsyntax-only -march=x86-64` (FenrirOS, musl + libc++): JUCE 8.0.15's juce_core.cpp and the
  juce_audio_processors headers, and every src/dsp/open303/*.cpp, compile. The RNN file and the plugin's
  JUCE-dependent files: see the report; the GUI could not be compiled on the host (no X11/ALSA headers).
- **Tests**: JC303_BUILD_TESTS=ON (upstream's option) and ctest: sequencer_test, lfo_test, the Open303 tests,
  oscillator_test, preset_test, tuning_test. preset_test is a JUCE console app linked to the plugin's shared code;
  it should run headless, but upstream has no CI that shows it (if it needs a display, exclude it with
  `ctest -E preset_test` and say so).
- **GUI**: upstream's default theme (midilabv2). The other themes in src/gui (amadeusp, midilab) are not built.
- **Formats**: VST2 only if Steinberg's VST2 SDK is in the tree (it is not: withdrawn SDK); AU is macOS-only.

## Default audio output (standalone)

JUCE's StandaloneFilterWindow: with JUCE_JACK off (JUCE's default), ALSA (PCM devices) is the default device type
and its list puts "default" first (juce_ALSA_linux.cpp), which is PipeWire. JC303 plays to the desktop's default
output without any change; it has no audio input. MIDI inputs (and its MIDI output, the sequencer's notes) are
chosen once in the settings dialog.

## Desktop entry (files/jc303.desktop)

Upstream ships none. Written here: Name=JC303, GenericName=Bass Line Synthesizer, Exec=JC303, Icon=jc303
(img/ICON_BIG.png, 1024×1024, in /usr/share/pixmaps), Categories=AudioVideo;Audio;Music;Midi;, Keywords with bass,
bassline, acid, 303, sequencer.

## AppStream add-on (files/org.fenriros.plugins.JC303.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (Carla Rack/Patchbay), `org.zrythm.Zrythm` (Gjallar) and `org.rncbc.qtractor`.

## Names and artwork (maintainer's attention)

"TB-303" and "Roland" are Roland's trademarks (as are Alpha Juno and JP-8000, names of JC303's oscillator models;
the filter models are named after the MS-20, ARP 4075, Oberheim SEM and EDP Wasp). Upstream's README calls JC303
"a Free Roland TB-303 clone", its default panel (img/jc303.png, the midilabv2 theme) reads "JC-303 Bass Line"
("Bass Line" was the TB-303's own name) with no Roland logo, and the engine's own menus say
"TB-303". The package ships upstream's names and artwork as they are. Our own texts (summary, desktop Comment,
add-on) say "modelled on the TB-303" and the keyword "303", not "Roland". The overdrive's model files are named
after the amplifiers and pedals they were captured from (Ibanez TS9/808 Tube Screamer, Boss MT-2, Mesa, ENGL, MXR,
Pro Co RAT, Big Muff, ...), as upstream ships them. Maintainer's call whether any of that is a problem.

## Licences

- JC303: GPL-3.0 (README: "GNU General Public License version 3"; no "or later": GPL-3.0-only). Open303 (rosic_*
  and the other Open303 files) and the Aciduino sequencer port: MIT. src/dsp/open303/dfl_*: AGPL-3.0-or-later
  (David Lowenfels, SPDX headers), so the binaries are AGPL-3.0 as distributed. The BYOD GuitarML port and its
  models: GPL-3.0 (its LICENSE; README: "distributed under the GPLv3 like the rest of this project").
- JUCE 8.0.15: AGPL-3.0 (its open-source option). Its bundled code: VST3 SDK (MIT), LV2 SDK (ISC), HarfBuzz (MIT),
  SheenBidi (Apache-2.0), zlib, libpng, libjpeg.
- clap, clap-helpers, clap-juce-extensions: MIT. chowdsp_utils: per module; the ones JC303 links are GPLv3
  (chowdsp_dsp_utils, chowdsp_plugin_base) and BSD-3-Clause (chowdsp_json and others). RTNeural, xsimd, math_approx:
  BSD-3-Clause. Variant: BSL-1.0.
- The licence files are installed in /usr/share/licenses/jc303/.

## History (newest first)

- 0.14.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
