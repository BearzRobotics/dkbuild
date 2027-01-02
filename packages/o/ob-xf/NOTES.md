# ob-xf

OB-Xf (the Surge Synth Team): a virtual analogue polyphonic synthesizer, the continuation of OB-Xd 2.11 (Vadim
Filatov's GPL release, later discoDSP's), with MPE, microtuning (MTS-ESP), themes and OB-Xd bank import. JUCE 8
(bundled), CMake. Built here: the standalone program (/usr/bin/OB-Xf), the LV2 plugin (/usr/lib/lv2/OB-Xf.lv2), the
VST3 plugin (/usr/lib/vst3/OB-Xf.vst3), the CLAP plugin (/usr/lib/clap/OB-Xf.clap) and, for the check only, the
Catch2 test runner.

## Source

Release v1.1.2 (2026-12-26, the latest; not the rolling "Nightly" release). The release asset
ob-xf-source-cce070f.tar.gz is the git tree with its submodules (JUCE 8.0.18, sst-basic-blocks, sst-cpputils,
sst-plugininfra, sst-cmake, clap-juce-extensions with clap and clap-helpers, fmt, SIMDe, MTS-ESP client, Catch2
2.13.9, melatonin_inspector, pybind11); its sha256 matches upstream's artifact_sha256sum.txt. 77 MB; no top
directory, so $srcdir is /build. Nothing is downloaded at build time: the CPM/FetchContent calls in sst-basic-blocks,
clap-juce-extensions and melatonin_inspector run only when those are built on their own; melatonin_inspector is
linked only in Debug builds and pybind11 only with OBXF_BUILD_PYTHON_BINDINGS (off).

## Build choices

- **-Werror off for clang** (sed + test): upstream's clang branch adds -Werror to the plugin; a newer clang's new
  -Wall warnings must not fail a release build (surge-xt's recipe does the same through Surge's own switch).
  Compiling the engine (SynthEngine::processBlock with all of src/engine) with clang 23, -Wall -Werror and
  upstream's -Wno-* flags on 2027-01-02 gave no warning; the GUI and JUCE files were not tried.
- **Catch2 and libc++** (sed + grep): Catch2 2.13.9's single header uses std::nothrow without <new>; checked with
  `clang++ -std=c++20 -fsyntax-only` (fails before, passes after).
- **CPU**: nothing adds -msse4.1 or -march; sst-basic-blocks' SIMD_MM() calls that OB-Xf uses are SSE2 (the SSE4.1
  ones, blendv/extract_epi32, are in headers OB-Xf does not include), and its own code calls SIMDe's FMA and
  mullo_epi32 directly (portable). Checked 2027-01-02: a file calling SynthEngine::processBlock compiles with
  `clang++ -std=c++20 -O2 -march=x86-64 -c` (no target-feature errors). Plain -march=x86-64.
- **musl**: JUCE 8.0.18 handles it already (<execinfo.h> with __has_include, stat64 and the nl_langinfo keys only
  with __GLIBC__); no change.
- **JACK**: JUCE_JACK stays at JUCE's default (off); the standalone plays through ALSA (below).
- **Version**: from the archive's BUILD_VERSION (v1.1.2, commit cce070f). CMakeLists.txt adds a fourth version
  part from the build date (string(TIMESTAMP), which follows SOURCE_DATE_EPOCH).
- **Install**: upstream's CMake install rule installs only the factory patches and themes, to
  /usr/share/Surge Synth Team/OB-Xf (the folder name has spaces; sst-plugininfra looks for it under the install
  prefix, then /usr/share). The program and plugins are copied from JUCE's artefacts, as upstream's make_deb.sh does.
- **Formats**: no VST2 (Steinberg's withdrawn SDK), no AU (macOS).
- **Tests**: obxf-tests (Catch2, headless, JUCE_HEADLESS_PLUGIN_CLIENT) runs in check, as upstream's CI runs it.

## Default audio output (standalone)

The standalone is JUCE's StandaloneFilterWindow. With JUCE_JACK off, JUCE's only device types are ALSA (PCM
devices) and "ALSA HW"; ALSA is the default type and its list puts "default" first (juce_ALSA_linux.cpp, "make sure
the default device is listed first"). ALSA's "default" PCM is PipeWire, so OB-Xf plays to the desktop's default
output without any change. It needs no audio input. MIDI inputs are ticked once in Options → Audio/MIDI Settings
(JUCE opens them automatically only on mobile systems); the choice is saved.

## Desktop entry (files/ob-xf.desktop)

Upstream ships none (its .deb has no desktop file). Written here: Name=OB-Xf, GenericName=Synthesizer,
Exec=OB-Xf, Icon=ob-xf (assets/binary/icon.svg, the icon JUCE builds into the program, in hicolor/scalable),
Categories=AudioVideo;Audio;Music;Midi;, Keywords=synthesizer;synth;analog;polyphonic;obxd;instrument;music;MIDI;plugin;.

## AppStream add-on (files/org.fenriros.plugins.OB-Xf.metainfo.xml)

Extends `ardour9` (LV2/VST3 instruments), `carla` (LV2, VST3, CLAP), `lmms` (through its Carla Rack and Carla
Patchbay instruments), `org.zrythm.Zrythm` (Gjallar: LV2, VST3, CLAP) and `org.rncbc.qtractor` (LV2, VST3, CLAP).
Not Audacity (an instrument).

## Names (maintainer's attention)

"OB-X" is a name of Oberheim's synthesizers; upstream calls the program OB-Xf (and its ancestor OB-Xd), with
"Oberheim" nowhere in the README, the About screen or the plugin metadata. The package uses the names exactly as
upstream ships them, and its own texts (desktop entry, add-on, summary) say "OB-Xd" but not "Oberheim".

## Licences

- OB-Xf: GPL-3.0-or-later (file headers; LICENSE). sst-basic-blocks: GPL-3.0-or-later. sst-cpputils,
  sst-plugininfra (its strnatcmp and tinyxml: Zlib), sst-cmake: MIT. clap, clap-helpers, clap-juce-extensions,
  fmt, SIMDe: MIT. MTS-ESP client: 0BSD.
- JUCE 8.0.18: AGPL-3.0 (its open-source option), so the binaries as distributed are under AGPL-3.0 too (GPL-3.0
  section 13 allows the combination). JUCE's bundled code: VST3 SDK (MIT), LV2 SDK (ISC), HarfBuzz (MIT),
  SheenBidi (Apache-2.0), zlib (Zlib), libpng (Libpng), libjpeg (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- Fonts compiled in (assets/binary): Jersey 20 (the Soft Type Project, OFL-1.1, stated in the font). **Trek.ttf**
  (used for the MIDI-learn pop-up) states no copyright or licence ("Generated by Fontographer 3.5"); upstream ships
  it in its GPL-3.0 repository with no note. Maintainer's call; it is compiled into the binaries (BinaryData), so
  leaving it out means changing the editor.
- Factory patches and themes: with the repository (GPL-3.0-or-later); no separate licence.
- The licence files are installed in /usr/share/licenses/ob-xf/.

## History (newest first)

- 1.1.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
