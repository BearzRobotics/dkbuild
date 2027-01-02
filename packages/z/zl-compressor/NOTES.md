# zl-compressor

ZL Compressor (ZL Audio, zsliu98): a compressor with a drawable, adjustable curve (threshold, ratio, knee, and
upward/expander shapes), side-chain input, peak/RMS detection, lookahead, oversampling up to 8x and a level/gain
analyser. JUCE 9 (ZL's fork), Highway SIMD, CMake. Built here: LV2 (/usr/lib/lv2/ZL Compressor.lv2, URI
https://github.com/ZL-Audio/ZLCompressor, declared a dynamics/compressor/expander plugin), VST3
(/usr/lib/vst3/ZL Compressor.vst3) and the standalone program /usr/bin/zl-compressor with a desktop entry.

## Source

Tag 0.6.1 (2026-09-28), the latest release (ZL's release workflow creates releases as pre-releases and promotes
them; 0.6.1 is a plain release on GitHub now). The tag archive, with its three submodules at the commits the tag
records:

- JUCE e66b8251: ZL-Audio's JUCE fork, JUCE's tag 9.0.2 plus four ZL commits (PopupMenu item tooltips, atomic
  latencySamples, a Path check as jassert, an X11 focus fix for editors). zl-equalizer and zl-splitter use a later
  commit of the same fork (on 9.0.5).
- highway 2607d3b5: ZL's fork, which at that commit is Google Highway's tag 1.4.0 exactly (ahead 0).
- zldsp_fft b741fb7a: ZL's own FFT library on Highway (Apache-2.0), an older commit than zl-equalizer's.

The system highway (1.4.0) is not used: upstream's CMake adds it with add_subdirectory and builds it for one
static target with its own flags.

## Build choices

- **Version**: cmake-includes/GitVersion.cmake (this project's older copy, FOOBAR_* variables) takes the version
  from `git describe`, and PamplejuceVersion.cmake reads it back from the VERSION file it writes; without .git it
  would be 0.0.0. A sed sets the fallback to 0.6.1 and the tag's commit 6d8c79c, and
  `-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON` keeps git out.
- **musl**: zldsp_fft's `sysconf(_SC_LEVEL1_DCACHE_SIZE)` / `_SC_LEVEL2_CACHE_SIZE` (glibc-only names) get the
  `defined()` guard the same file already has for _SC_LEVEL1_DCACHE_LINESIZE; musl then takes the defaults (32 KiB,
  256 KiB), which only choose FFT block sizes. The same change as zl-equalizer and zl-splitter.
- **LV2 classes**: upstream's CMake runs packaging/patch_lv2.py (Python 3) after JUCE writes the .ttl files, to add
  lv2:DynamicsPlugin, CompressorPlugin and ExpanderPlugin; python is a hostdep, and the install step checks that
  dsp.ttl got them.
- **CPU**: `ZL_HWY_STATIC_TARGET=SSE2` → `-march=x86-64` for everything (upstream's "Linux-x86-64" release); Highway
  is compiled for that one static target, with no run-time dispatch.
- **ZL_JUCE_COPY_PLUGIN=FALSE**: upstream's default copies the plugins into the build user's home.
- Formats: upstream's Linux list, VST3, LV2 and Standalone. ZL_MAX_OVERSAMPLE_RATE stays at upstream's 3 (8x).
- JUCE 9 handles musl itself; JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream.
- **libxi-devel / libxi**: JUCE 9 added XInput2 (JUCE_USE_XINPUT, on by default): juce_gui_basics includes
  <X11/extensions/XInput2.h> and opens libXi.so.6 with dlopen, beside the six X11 libraries every JUCE 6+ recipe
  lists (found by the sg-323 syntax check with JUCE 9.0.7; ZL's fork has the same code).
- No test suite in the build (upstream's CI runs pluginval): `!check`.
- **Standalone installed** as /usr/bin/zl-compressor (upstream's file is "ZL Compressor", with a space). Desktop entry
  written here; icon: upstream's docs/logo.svg as hicolor/scalable/apps/zl-compressor.svg.

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++20 -march=x86-64 -fsyntax-only`, against the repository's
alsa-lib, freetype, fontconfig and X11 headers, with the fork's JUCE, Highway and zldsp_fft, after the zldsp_fft
change): every source/*.cpp compiles except where it uses the generated BinaryData.h (a stand-in here). The
fork's juce_core, juce_gui_basics (with libXi's headers), juce_audio_processors and juce_audio_devices compile too.
Not checked: configure, link, the build.

## Default audio (standalone)

JUCE 9's StandaloneFilterWindow. ZL does not set JUCE_JACK (default 0), so ALSA is the only device type and its
"default" device (PipeWire) is listed first. As an effect with an input, JUCE starts with "Mute audio input" on: the
output plays and the input is not used until the user unticks it, which is the outputs-only rule with no change.
Its side-chain input bus has no source in the standalone. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.ZLCompressor.metainfo.xml)

Extends the hosts that load LV2 or VST3 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

ZL Compressor: AGPL-3.0 (LICENSE.md; headers say "Version 3": AGPL-3.0-only). Compiled in: JUCE 9 AGPL-3.0 (its
VST3 SDK MIT; LV2 headers ISC; zlib, libpng, jpeglib: Zlib, Libpng, IJG; HarfBuzz MIT, SheenBidi Apache-2.0),
Highway Apache-2.0 OR BSD-3-Clause, zldsp_fft Apache-2.0, Material Design icons Apache-2.0, Pamplejuce's CMake MIT,
and the Inter font (assets/font; OFL-1.1, the licence zl-equalizer's licenses/inter_OFL.md carries; this tree's
licenses/ folder has no file for it). Upstream's licenses/ folder, zldsp_fft's and the VST3 SDK's licences are
installed.

## History (newest first)

- 0.6.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
