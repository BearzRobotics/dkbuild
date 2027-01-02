# noise-repellent

Luciano Dato's spectral noise reduction plugin, on libspecbleach (packages/l/libspecbleach): it learns the profile
of a steady noise (hiss, hum, fan, room tone) from a passage where only the noise plays, or estimates it
adaptively, then removes it with masking and transient protection and a choice of smoothing methods; residual
listening and a spectrum display. 0.5.0 is a JUCE 8 rewrite (the old C/meson LV2 is gone). Installed as
`/usr/lib/lv2/Noise Repellent.lv2` (URI https://github.com/lucianodato/noise-repellent#v0) and
`/usr/lib/vst3/Noise Repellent.vst3`; no standalone program upstream.

For a singer: clean a vocal take's background noise in Ardour or Audacity (learn on the silence before the
singing, then process), or live on a microphone channel in Carla.

## Source

Release tag v0.5.0 (2026-12-13), the latest, and JUCE 8.0.15 (the tag's archive; the release's CMakeLists.txt
pins `GIT_TAG 8.0.15` in FetchContent). libspecbleach and FreeType come from the system.

## Build choices

- Upstream's "downstream packaging" switches (README.md): `USE_SYSTEM_SPECBLEACH=ON` (pkg-config specbleach and
  specbleach-extras; libspecbleach is built with its extras for this), `USE_SYSTEM_FREETYPE=ON`. Their default
  fetches FreeType 2.13.3 and libspecbleach from git, builds them static, hides pkg-config's freetype2 behind a
  fake pkg-config script and links with `-static-libstdc++ -Wl,--exclude-libs,ALL`, for portable binaries; none of
  that applies with the system libraries (CMakeLists.txt skips it when a USE_SYSTEM_ switch is on).
- JUCE: `USE_SYSTEM_JUCE` would want an installed JUCE CMake package, which is not packaged; instead
  `FETCHCONTENT_SOURCE_DIR_JUCE=/build/JUCE-8.0.15` points upstream's FetchContent at the source entry and
  `FETCHCONTENT_FULLY_DISCONNECTED=ON` forbids any download. No change to upstream's files.
- Formats: `NOISE_REPELLENT_FORMATS="VST3;LV2"` (upstream's list adds AU, macOS only).
- Tests off (`ENABLE_PLUGIN_TESTS=OFF`, `BUILD_TESTING=OFF`, !check): the nine test programs each compile the
  plugin sources and all of JUCE's modules again, and all of them create the plugin's editor or JUCE's GUI
  message loop, which needs an X display; upstream's CI runs them under `xvfb-run`. xserver-xorg has xvfb-run, so
  they could be tried in check later (checkdeps xserver-xorg, `xvfb-run -a ctest`); no recipe runs an X server in
  the sandbox yet (the maintainer's call).
- JUCE 8.0.15 and musl: execinfo.h only with `__has_include`, stat64 and the `_NL_ADDRESS_*` locale keys only with
  `__GLIBC__` (checked in the source); libatomic is linked only when std::atomic needs it (JUCECheckAtomic). As the
  dexed recipe (JUCE 8.0.17), no change expected. JUCE_WEB_BROWSER=0 and JUCE_USE_CURL=0 are upstream's. No
  `juce_recommended_lto_flags` linked, no CPU flags: JUCE uses SSE2 only; libspecbleach chooses AVX at run time.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build): the six plugin sources pass
  `clang++ -std=c++20 -fsyntax-only -march=x86-64` with libc++ against the JUCE 8.0.15 modules and libspecbleach
  0.5.0's headers. The full build (JUCE needs ALSA, X11 and FreeType headers the machine does not have) was not
  tried.
- The ffmpeg lv2 filter cannot host it (JUCE's LV2 wrapper refuses to instantiate without the options feature,
  which ffmpeg does not give), so the dktest uses carla-discovery for both formats.

## Licences

noise-repellent: GPL-3.0-or-later. JUCE 8 modules: AGPL-3.0-only (or JUCE's commercial licence), with its bundled
third-party code: VST3 SDK (MIT), LV2 headers (ISC), zlib (Zlib), libpng (Libpng), libjpeg (IJG), SheenBidi
(Apache-2.0), HarfBuzz (MIT) and others (as the dexed recipe lists them). libspecbleach (LGPL-2.1-or-later) is its
own package.

## AppStream add-on (files/org.fenriros.plugins.NoiseRepellent.metainfo.xml)

Extends the hosts that load LV2 or VST3 effects: `ardour9`, `carla`, `lmms` (through Carla),
`org.audacityteam.Audacity`, `org.audacityteam.Audacity3` and `org.zrythm.Zrythm` (Gjallar). Keywords: noise,
noise reduction, denoise, hiss, hum, restoration, voice, vocals, singing, microphone, podcast.

Not `com.github.wwmm.easyeffects`: its noise reduction is built in (rnnoise), and it loads external plugins only
by the names its effects are written for (LSP, Calf, ZamAudio, x42, MDA, DeepFilterNet's LADSPA, ...;
packages/e/easyeffects NOTES.md), not noise-repellent.

## History (newest first)

- 0.5.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
