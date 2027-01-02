# ambix

ambiX (Matthias Kronlachner): an Ambisonic plugin suite in the ambiX convention (ACN order, SN3D), made with JUCE 8
and CMake. 13 plugins: ambix_binaural (binaural decoding with impulse responses of real loudspeaker rooms),
ambix_decoder, ambix_converter (FuMa/ambiX, 2D/3D), ambix_directional_loudness, ambix_encoder (multi-source, OSC,
network discovery), ambix_maxre, ambix_mirror, ambix_move (6DoF-like translation), ambix_rotator, ambix_rotator_z,
ambix_vmic (virtual microphones), ambix_warp, ambix_widening. Built here: VST3 (/usr/lib/vst3/<name>.vst3, any order
up to 7th: upstream's "universal" build), LV2 (/usr/lib/lv2/<name>_o5.lv2: LV2 is a fixed-order build, 5th order,
upstream's AMBI_ORDER default), the standalones (/usr/bin/<name>) and ambix Visualizer (/usr/bin/ambix_visualizer, a
window that shows the encoders' sources, found over the local network), with a desktop entry.

## Source

Tag v0.5.2 (2026-12-19), the latest release (133 MB: ambix_binaural/Presets holds 173 MB of impulse responses).
Submodules at the commits the tag records: JUCE 7c9d3783 = JUCE's tag 8.0.13 (the tag archive); eigen 3147391d =
Eigen's tag 3.4.0 (GitLab archive of the commit).

- **Eigen**: the tree's eigen is 5.0.1; ambix's CMake forces its own eigen/ directory (EIGEN3_INCLUDE_DIR ... FORCE,
  "bypasses any ambient/system installs") because a system Eigen's Macros.h broke FindEigen3's version probe. Eigen
  is header-only and only used while compiling; upstream's pinned 3.4.0 is used rather than editing that.

## Build choices

- **Formats**: VST3, LV2, the standalones and the visualizer. VST2 (upstream's default ON) needs Steinberg's VST2
  SDK, not free software: BUILD_VST=OFF. BUILD_TESTHOST (a test harness) off.
- ambix's CMake applies JUCE_patches/ (VST3 bus-layout round-trip, network discovery) to the JUCE copy with GNU
  patch while configuring: `patch` is a hostdep. Its GCC 9 patch is skipped with clang.
- zita-convolver (WITH_ZITA_CONVOLVER) stays off as upstream: the plugins' own convolver is the one used on every
  platform; zita-convolver would be an alternative engine, not a missing feature.
- **CPU**: upstream adds -msse3 to every C and C++ file on x86 ("to make the convolver build under linux happy");
  the x86-64 baseline has only SSE2. The sed removes it. The one SSE3 user is MtxConv.cpp's complex multiply
  (_mm_moveldup_ps, _mm_movehdup_ps, _mm_addsub_ps): it is taken only when the compiler targets SSE3
  (`&& defined (__SSE3__)`), otherwise the file's own scalar loop (same arithmetic; the compiler vectorises it with
  SSE2). Checked on the host (clang 23, `-march=x86-64 -O1 -c`, JUCE 8.0.13 and FFTW headers, a stub JuceHeader.h):
  the original file fails ("always_inline function '_mm_moveldup_ps' requires target feature 'sse3'"), the edited
  one compiles. The rest (common/MyConvolver's xmmintrin, _mm_load_pd) is SSE/SSE2.
- **Preset folder**: ambix_binaural and ambix_decoder search only ~/.config/ambix/binaural_presets
  (JUCE's userApplicationDataDirectory; upstream's README still says ~/ambix/binaural_presets). The presets are
  installed in /usr/share/ambix/binaural_presets, and a one-line sed makes the plugins use that folder when the user
  has none of their own (a user folder still wins). The file has CRLF line ends.
- JUCE 8.0.13 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__): no JUCE edits.
- Tests: tests/ is a Python suite (pytest with Spotify's pedalboard, scipy, pluginval and the test host), set up in
  a venv from PyPI: `!check`.

## ambix-binaural-presets (subpackage)

/usr/share/ambix/binaural_presets: upstream's ambix_binaural_presets v0.1.4 (92 .config files with their impulse
responses: cube, hexagon, icosahedron, em32 and the IEM, Mumuth and other halls' layouts), 173 MB. A subpackage with
`install_if = ["ambix"]`: installed with ambix unless the user removes it. The plugins work without it (their
"open from file" loads any preset).

## Default audio (standalones)

ambix vendors its own Linux standalone host (common/standalone): JUCE's ALSA type plus its own JACK device (ports
sized to the plugin's channel count, no auto-connect). Upstream switches to that JACK device on a first start
(preferJackBackendIfFreshInstall), so a new user's standalone would run as a JACK client with nothing connected:
no sound. The sed removes that call: the standalones start on JUCE's first type, ALSA, whose "default" device
(PipeWire's default sink and source) JUCE lists first; JACK stays in the audio settings for multichannel routing,
and a saved choice is kept as before. The JACK device never names jackd's system:playback_N ports. Not tested on a
running system.

## Desktop entry, AppStream add-on

- files/ambix-visualizer.desktop (upstream ships none), icon: ambix_visualizer/resources/icon.png (1024x1024). The
  plugin standalones get no entries (13 tools meant for a DAW).
- files/org.fenriros.plugins.ambix.metainfo.xml extends `ardour9`, `carla`, `lmms`, `org.rncbc.qtractor`,
  `org.zrythm.Zrythm`, `element`, `com.giadamusic.Giada`. Not Audacity: Ambisonic plugins need 4 to 64 channels.

## Licences

- ambix: GPL-2.0-or-later (COPYING, source headers); the binaural presets: GPL-2.0-or-later by their README.
- JUCE 8: AGPL-3.0-only (the open-source option), so the plugins as distributed are under AGPL-3.0 as well; VST3 SDK
  MIT, JUCE's bundled zlib, libpng, libjpeg as in JUCE-LICENSE.md.
- Eigen 3.4.0: MPL-2.0 (headers only).

## Not checked

Only MtxConv.cpp was compiled (above). Nothing was built; configure (the JUCE patches applied by CMake), linking and
the plugins are unchecked. musl: grep outside JUCE for execinfo, __GLIBC__, stat64, _NL_: nothing.

## History (newest first)

- 0.5.2 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
