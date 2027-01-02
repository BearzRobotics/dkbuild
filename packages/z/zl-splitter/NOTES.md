# zl-splitter

ZL Splitter (ZL Audio, zsliu98): splits a stereo signal into two stereo outputs, by Left/Right, Mid/Side, Low/High
(IIR or FIR crossover), Transient/Steady or Peak/Steady, with a spectrum/magnitude/waveform display; the host routes
each output to its own chain (process the transients, the side or the lows separately). JUCE 9 (ZL's fork),
Highway SIMD, CMake. Built here: LV2 (/usr/lib/lv2/ZL Splitter.lv2, URI https://github.com/ZL-Audio/ZLSplitter) and
VST3 (/usr/lib/vst3/ZL Splitter.vst3).

## Source

Tag 0.4.0 (2026-11-07), the latest release (ZL's release workflow creates releases as pre-releases and promotes
them; 0.4.0 is a plain release on GitHub now). The tag archive, with its three submodules at the commits the tag
records: JUCE 68492e33 (ZL-Audio's fork: JUCE 9.0.5 plus five ZL commits; the same commit as zl-equalizer),
highway 2607d3b5 (ZL's fork at Google Highway's tag 1.4.0 exactly) and zldsp_fft 73e96f1c (ZL's FFT library, the
same commit as zl-equalizer). The system highway is not used: upstream's CMake adds it with add_subdirectory for
one static target with its own flags.

## Build choices

- **No standalone** (the maintainer may want it back): upstream's Linux formats are VST3, LV2 and Standalone, and its
  release zip has the standalone. The plugin has one stereo input and two stereo output buses ("Output 1", "Output
  2"); on its own, JUCE's standalone would send both pairs to the default device's first four channels, so on a
  stereo output only the first part of the split is heard, and the input starts muted. A splitter does its job only
  inside a host that routes the two outputs, so only the plugins are built (ZL_JUCE_FORMATS="VST3;LV2"). Building it
  is one word in the recipe (and a desktop entry, as zl-equalizer has).
- **Version**: GitVersion.cmake's fallback set to 0.4.0 and the tag's commit 1e14d2f by a sed (the tag archive has
  no .git; it would be 0.0.0), and `-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON`.
- **musl**: zldsp_fft's `sysconf(_SC_LEVEL1_DCACHE_SIZE)` / `_SC_LEVEL2_CACHE_SIZE` (glibc-only names) get the
  `defined()` guard the same file already has for _SC_LEVEL1_DCACHE_LINESIZE; musl then takes the defaults (32 KiB,
  256 KiB), which only choose FFT block sizes. The same change as zl-equalizer and zl-compressor.
- **CPU**: `ZL_HWY_STATIC_TARGET=SSE2` → `-march=x86-64` for everything (upstream's "Linux-x86-64" release); Highway
  is compiled for that one static target, with no run-time dispatch.
- **ZL_JUCE_COPY_PLUGIN=FALSE**: upstream's default copies the plugins into the build user's home.
- JUCE 9 handles musl itself; JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream.
- **libxi-devel / libxi**: JUCE 9 added XInput2 (JUCE_USE_XINPUT, on by default): juce_gui_basics includes
  <X11/extensions/XInput2.h> and opens libXi.so.6 with dlopen, beside the six X11 libraries every JUCE 6+ recipe
  lists (found by the sg-323 syntax check with JUCE 9.0.7; ZL's fork has the same code).
- No test suite in the build (upstream's CI runs pluginval): `!check`.

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++20 -march=x86-64 -fsyntax-only`, against the repository's
alsa-lib, freetype, fontconfig and X11 headers, with the fork's JUCE, Highway and zldsp_fft, after the zldsp_fft
change): every source/*.cpp compiles except where it uses the generated BinaryData.h (a stand-in here;
top_panel.cpp stops at the error limit on those). The fork's juce_core, juce_gui_basics (with libXi's headers),
juce_audio_processors and juce_audio_devices compile too. Not checked: configure, link, the build.

## AppStream add-on (files/org.fenriros.plugins.ZLSplitter.metainfo.xml)

Extends the hosts that load LV2 or VST3 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

ZL Splitter: AGPL-3.0 (LICENSE.md; headers say "Version 3": AGPL-3.0-only). Compiled in: JUCE 9 AGPL-3.0 (its VST3
SDK MIT; LV2 headers ISC; zlib, libpng, jpeglib: Zlib, Libpng, IJG; HarfBuzz MIT, SheenBidi Apache-2.0), Highway
Apache-2.0 OR BSD-3-Clause, zldsp_fft Apache-2.0, Jukka Suomela's median filter (MIT, the transient splitter),
Material Design icons Apache-2.0, Pamplejuce's CMake MIT, and the Inter font (assets/font; OFL-1.1, as
zl-equalizer's licenses/inter_OFL.md says; no file for it in this tree's licenses/). Upstream's licenses/ folder
(which includes zldsp_fft's) and the VST3 SDK's licence are installed.

## History (newest first)

- 0.4.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
