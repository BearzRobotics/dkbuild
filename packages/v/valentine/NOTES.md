# valentine

Valentine (Tote Bag Labs, Jose Diaz Rohena): a compressor and distortion processor inspired by the crushed sound of
Justice's "†": input gain drives compression and saturation together, Crush adds bit reduction, and with room sound
and short release it pumps and breathes. JUCE 8, CMake. Built here: the VST3 plugin (`/usr/lib/vst3/Valentine.vst3`)
and the standalone program `/usr/bin/valentine` with a desktop entry.

## Source

Release v1.2.0 (2026-12-31, the latest tag; GitHub tote-bag-labs/valentine). Its one git submodule, libs/JUCE,
records ea77444, JUCE's tag 8.0.16-security: that tag archive. Catch2 v3.4.0 (what CMakeLists.txt's FetchContent
asks for) is a source entry and is handed to FetchContent (`FETCHCONTENT_SOURCE_DIR_CATCH2`,
`FETCHCONTENT_FULLY_DISCONNECTED`). Nothing is downloaded at build time.

## Decisions

- **Formats**: upstream's list is AU, VST3, Standalone; AU is macOS only. No LV2 upstream (it could be added to
  FORMATS, JUCE 8 supports it; left as upstream ships it).
- **COPY_PLUGIN_AFTER_BUILD=OFF** (upstream's option, ON on Linux, copies into the builder's $HOME).
- **musl**: JUCE 8.0.16 carries its own fixes (execinfo.h with `__has_include`, stat64 and the `_NL_ADDRESS_*`
  locale keys only with glibc): no edits.
- **CPU flags**: none upstream; `juce_recommended_lto_flags` (-flto) left as upstream.
- **Build ID**: InfoPanel shows `git rev-parse` of the source tree, which a tarball does not have (empty or
  "unknown"); left.
- **Tests**: upstream's Catch2 suite (`build/Tests`, 90-odd cases: DSP, processor, presets, meters). Catch2's test
  discovery is moved from build time (POST_BUILD, which runs the test program while building) to ctest time
  (`CMAKE_CATCH_DISCOVER_TESTS_DISCOVERY_MODE=PRE_TEST`); the check runs the program itself. Upstream's CI runs it
  under Xvfb; the meter and preset tests create the editor (`createEditor()`) but never put it on screen, so they
  should run without a display. If they do not, run `build/Tests '~[meters]'` and leave PresetTests' two editor
  cases out (say so here).
- Desktop entry written here (files/valentine.desktop; upstream ships none and no icon, so the theme's audio-card).

## Default audio (standalone)

JUCE's StandaloneFilterWindow; Valentine does not set JUCE_JACK (JUCE 8 defaults it to 0), so ALSA is the only device
type, and JUCE's ALSA type lists "default" (PipeWire) first. As an effect with an input, JUCE starts with the input
muted ("Mute audio input"): output to the default device, input unused until the user unticks it, which is the
outputs-only rule with no change. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.Valentine.metainfo.xml)

Extends the hosts that load VST3 effects: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` and
`org.audacityteam.Audacity3`.

## Checked without a build (2027-01-02)

`clang++ -std=c++20 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of every src/ and libs/tote_bag/ .cpp (22)
and JUCE 8.0.16's juce_core.cpp, against the repository's ALSA/X11/freetype/fontconfig headers, with stand-ins for the
generated BinaryData.h and version.h: no errors. Not checked: the JUCE wrappers, juceaide, linking, the tests.

## Licences

- Valentine: GPL-3.0 (LICENSE; no "or later" in the sources: GPL-3.0-only).
- Roboto and Roboto Mono (src/gui/assets/fonts, compiled in): Apache-2.0 (Google Fonts; no licence file in the tree).
- JUCE 8: AGPL-3.0 (its open-source option); its VST3 SDK: MIT (LICENSE.txt); LV2 parts ISC; zlib, libpng, jpeglib
  (Zlib, Libpng, IJG); FLAC and Ogg Vorbis BSD-3-Clause; HarfBuzz MIT; SheenBidi Apache-2.0.
- Catch2 (BSL-1.0) is only linked into the test program, not shipped.

## History (newest first)

- 1.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
