# ysfx

ysfx: a host for JSFX, the text-file audio and MIDI effects of REAPER's EEL2 language (compiled to machine code when
loaded). Joep Vanlier's fork ("ysfx-s", Saike) of Jean Pierre Cimalando's ysfx, which is unmaintained; the fork adds
newer JSFX features, an editor and fixes. CMake, JUCE 8 for the plugin. Built here:

- the plugins, VST3 and CLAP: "ysfx-s FX" (an effect) and "ysfx-s instrument" (the same host registered as an
  instrument, for JSFX that make sound from MIDI). The user loads a .jsfx file in the plugin's window.
- libysfx.a and ysfx.h (upstream's library is static only; ysfx-devel), and ysfx_tool (compiles a JSFX and prints
  what it declares; useful to check a JSFX).

Carla carries its own copy of (the original) ysfx for its JSFX support; this package is the plugin for every other
host.

## Source

Tag v0.0.47 (2026-08-19; GitHub JoepVanlier/ysfx, fork of jpcima/ysfx, which has no tags). Submodules at the commits
the tag records: thirdparty/dr_libs (f13cbcfd), thirdparty/clap-juce-extensions (24e70f7f) and its clap-libs/clap
(df8f16c6) and clap-libs/clap-helpers (7b53a685). FetchContent downloads in cmake.plugin.txt and cmake.tests.txt
come from the source list: JUCE 8.0.6 and Catch2 2.13.7 (FETCHCONTENT_SOURCE_DIR_JUCE / _CATCH; their SHA512s in
upstream's CMake match the archives). WDL (EEL2, LICE, SWELL), stb and nlohmann json are in the tree itself.

## Decisions

- **Release status (maintainer's call).** GitHub marks every one of ysfx's 47 releases a pre-release (0.0.x); there
  has never been a plain release. The newest tag is taken as the release, as the docs/audio-plugins.md inventory
  did ("v0.0.47 (tag)"). If that does not count, this package waits for a non-pre-release, or is covered by the
  snapshot opt-in.
- **Formats as upstream: VST3 and CLAP.** Upstream builds no LV2 and no standalone (AU is macOS only). LV2 would
  need an invented URI; every host here that loads LV2 also loads VST3 or CLAP.
- **No standalone, so no default-audio question**: the plugins use the host's audio.
- **CPU.** No -march/-msse flags anywhere. EEL2's code generator is x86-64 assembly (sources/eel2-gas,
  asm-nseel-x64-sse.S): its instructions are SSE2 and x87 only (checked by listing them), the x86-64 baseline.
  Upstream's own YSFX_PORTABLE (EEL's slower C interpreter) is for platforms without it. The JIT needs writable then
  executable memory (mprotect); no PaX-style policy is in FenrirOS.
- **fts(3).** ysfx uses fts to walk JSFX import directories when the C library has it; musl has not. ysfx's CMake
  test then fails (it links without -lfts) and the code takes its own opendir() walk (YSFX_NO_FTS), which does the
  same. musl-fts is not needed.
- **libc++**: sources/ysfx_utils.cpp calls atof/strtod without <cstdlib> (libstdc++ gives it through <cstring>):
  a sed adds the include. Checked with `clang++ -std=c++17 -march=x86-64 -fsyntax-only` on this host: every file of
  sources/, tools/, the LICE/stb loaders and a SWELL file compile after it (ysfx_utils.cpp fails before).
- **JUCE 8.0.6 on musl/clang**: four changes, the same as the vaporizer2 and stochas recipes (execinfo.h only where
  it exists; stat, not stat64, outside glibc; JUCE's BSD branch for the language and region instead of glibc's
  _NL_ADDRESS_* keys; the AudioPluginInstance short[][2] constructor that clang 19+ rejects removed). Checked with
  clang 23 -fsyntax-only: juce_core.cpp stops at execinfo.h and juce_audio_processors.h at that constructor before
  the changes; juce_core, juce_events and juce_audio_processors.h compile after. The GUI modules need X11/freetype
  headers this host has not: not checked.
- **YSFX_PLUGIN_COPY off**: upstream's default copies the built plugins into the build user's ~/.vst3 and ~/.clap.
- **Stray install rules**: JUCE, clap and clap-helpers install their CMake files, headers, juceaide and clap.pc
  although they are added EXCLUDE_FROM_ALL (as the element recipe found); the install step removes them and checks
  that only ysfx_tool, ysfx.h and libysfx.a came from `cmake --install`.
- **Tests**: upstream's Catch2 suite (YSFX_TESTS: parsing, sliders, MIDI, WAV/FLAC, presets, serialization, file
  system, integration; libsndfile for the audio file tests) runs in check; none needs a display or network.

## Where JSFX files go

The plugin's file browser opens ~/.config/REAPER/Effects first (userApplicationDataDirectory + REAPER/Effects); it
has no system-wide JSFX directory. A JSFX pack (tilr-jsfx, saike-jsfx, REAPER's stock JSFX) installed under
/usr/share would be found through the browser; a pack should say where it installs in its description.

## AppStream add-on (files/org.fenriros.plugins.ysfx.metainfo.xml)

ysfx has no desktop entry, so no catalog id of its own: JSFX packs cannot extend it in the catalog. Its add-on
extends the hosts that load VST3 or CLAP effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada` (VST3), and
`org.audacityteam.Audacity` / `org.audacityteam.Audacity3` (both load VST3 effects). A JSFX pack could extend the
same hosts plus `carla` (Carla's own JSFX support), with ysfx in its rundeps.

## Licences

- ysfx: Apache-2.0 (LICENSE, file headers). The plugin as built with JUCE 8 is AGPL-3.0 (plugin_license/LICENSE,
  README: "this distribution of the plugin is licensed under aGPLv3"); JUCE 8: AGPL-3.0 (the open-source option).
- JUCE's VST3 SDK in 8.0.6: Steinberg's VST3 licence or GPL-3.0, taken as GPL-3.0. JUCE's zlib, pnglib, jpeglib
  (Zlib, Libpng, IJG), HarfBuzz and SheenBidi (MIT, Apache-2.0).
- WDL (EEL2, LICE, SWELL, fft): Zlib (thirdparty/WDL/LICENSE.txt). dr_libs: Unlicense OR MIT-0. stb: MIT OR
  Unlicense. nlohmann json: MIT. clap, clap-helpers, clap-juce-extensions: MIT. Catch2 (BSL-1.0): tests only.

## History (newest first)

- 0.0.47 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
