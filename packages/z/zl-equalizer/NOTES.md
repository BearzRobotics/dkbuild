# zl-equalizer

ZL Equalizer 2 (ZL Audio, zsliu98): a dynamic equalizer: up to 24 bands, each static or dynamic (threshold,
side-chain, own detector), stereo/left/right/mid/side per band, linear-phase or minimum-phase modes, a spectrum
analyser, collision display and EQ matching against a target (NLopt does the fit). JUCE 9 (ZL's fork), Highway
SIMD, CMake. Built here: LV2 (/usr/lib/lv2/ZL Equalizer 2.lv2, URI https://github.com/ZL-Audio/ZLEqualizer2), VST3
(/usr/lib/vst3/ZL Equalizer 2.vst3) and the standalone program /usr/bin/zl-equalizer with a desktop entry.

## Source

Tag 1.4.2 (2026-11-09), the latest release (ZL's release workflow creates releases as pre-releases and promotes
them; 1.4.2 is a plain release on GitHub now). The tag archive, with its four submodules at the commits the tag
records (`gh api repos/ZL-Audio/ZLEqualizer/contents/<path>?ref=1.4.2`):

- JUCE 68492e33: ZL-Audio's JUCE fork, JUCE's tag 9.0.5 plus five ZL commits (PopupMenu item tooltips, atomic
  latencySamples, a Path check as jassert, an X11 focus fix for editors, FreeType without system fallback
  typefaces). The same commit as zl-splitter.
- highway 2607d3b5: ZL's fork, which at that commit is Google Highway's tag 1.4.0 exactly (compare: ahead 0).
- nlopt ab0fd1ca: ZL's fork at a 2024-11-12 commit of NLopt's master (ahead 0: no ZL changes).
- zldsp_fft 73e96f1c: ZL's own FFT library on Highway (Apache-2.0).

The system's highway (1.4.0) and nlopt (2.11.0) packages are not used: upstream's CMake adds both with
add_subdirectory and builds Highway for one static target with its own flags (below); using the system copies would
mean rewriting that CMake, not a switch.

## Build choices

- **Version**: cmake-includes/GitVersion.cmake takes the version from `git describe`; the tag archive has no .git,
  so it would fall back to 0.0.0 (the VST3/LV2 version and the about box). A sed sets the fallback to 1.4.2 and the
  tag's commit ba87672, and `-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON` keeps git out, so a repository around the build
  directory cannot change it.
- **musl**: zldsp_fft's cache-size queries call `sysconf(_SC_LEVEL1_DCACHE_SIZE)` and `_SC_LEVEL2_CACHE_SIZE`
  whenever `__linux__` is defined; those names are glibc-only. A perl edit adds `&& defined(<name>)` to both
  `#elif`s, as the same file already does for _SC_LEVEL1_DCACHE_LINESIZE, so musl takes the defaults (32 KiB L1,
  256 KiB L2). They only choose the FFT's block sizes (the switch between its L1 and hybrid algorithms), not its
  result. Followed by two greps.
- **CPU**: `ZL_HWY_STATIC_TARGET=SSE2`, which upstream's CMake turns into `-march=x86-64` for everything (upstream's
  "Linux-x86-64" release; its AVX2 release uses x86-64-v3). Highway is compiled for that one static target
  (HWY_COMPILE_ONLY_STATIC, upstream's choice), so there is no run-time dispatch and no instruction above the
  baseline.
- **ZL_JUCE_COPY_PLUGIN=FALSE**: upstream's default copies the plugins into the build user's home.
- **Formats**: upstream's Linux list, VST3, LV2 and Standalone (the release's Linux zip has the same three).
- NLopt's language bindings (Python, Octave, Guile, SWIG) off: they are not used by a plugin, and NLopt would build
  them only if it found their tools in the build root. Luksan's solvers stay on (NLopt's default; LGPL).
- JUCE 9 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__); ZL's fork keeps that. JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream: no network code.
- **libxi-devel / libxi**: JUCE 9 added XInput2 (JUCE_USE_XINPUT, on by default): juce_gui_basics includes
  <X11/extensions/XInput2.h> and opens libXi.so.6 with dlopen, beside the six X11 libraries every JUCE 6+ recipe
  lists (found by the sg-323 syntax check with JUCE 9.0.7; ZL's fork has the same code).
- No test suite in the build (upstream's CI runs pluginval): `!check`.
- **Standalone installed** as /usr/bin/zl-equalizer: upstream's file is "ZL Equalizer 2", with spaces. JUCE keeps
  the standalone's settings by the plugin name, not the file name. Desktop entry written here
  (files/zl-equalizer.desktop), icon: upstream's docs/logo.svg as hicolor/scalable/apps/zl-equalizer.svg.

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++20 -march=x86-64 -fsyntax-only`, against the repository's
alsa-lib, freetype, fontconfig and X11 headers, with the fork's JUCE, Highway, NLopt's API header and zldsp_fft):
every source/*.cpp compiles after the zldsp_fft change, except for the generated BinaryData.h (a stand-in; one
file, ui_setting_panel.cpp, uses its icons); before the change, every file that includes zldsp_fft stops at the two
sysconf names. The fork's juce_core, juce_gui_basics (with libXi's headers), juce_audio_processors and
juce_audio_devices compile too. Not checked: configure, link, the build.

## Default audio (standalone)

JUCE 9's StandaloneFilterWindow. ZL does not set JUCE_JACK (JUCE defaults it to 0), so ALSA is the only device
type, and JUCE's ALSA type lists "default" first: PipeWire's default sink and source through its ALSA plugin, with
no saved settings. As an effect with an input, JUCE starts with "Mute audio input" on (against feedback through the
speakers): the output plays and the input is not used until the user unticks it, which is the outputs-only rule
with no change. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.ZLEqualizer.metainfo.xml)

Extends the hosts that load LV2 or VST3 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

ZL Equalizer: AGPL-3.0 (LICENSE.md; the file headers say "Version 3", no "or later": AGPL-3.0-only). Compiled in:
JUCE 9 AGPL-3.0 (its VST3 SDK MIT; LV2 headers ISC; zlib, libpng, jpeglib: Zlib, Libpng, IJG; HarfBuzz MIT,
SheenBidi Apache-2.0), Highway Apache-2.0 OR BSD-3-Clause, zldsp_fft Apache-2.0, NLopt MIT with Luksan's solvers
LGPL-2.1-or-later (so the library as built is LGPL, nlopt/COPYING), Inter font OFL-1.1, Material Design icons
Apache-2.0, Pamplejuce's CMake MIT. upstream's licenses/ folder and the NLopt, zldsp_fft and VST3 SDK files are
installed.

## History (newest first)

- 1.4.2 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
