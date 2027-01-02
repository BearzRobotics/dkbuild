# roomreverb

ElephantDSP Room Reverb (Christian Voigt): a mono/stereo to stereo algorithmic reverb with 49 presets (small to
very large rooms in bright, dark, drum, vocal, tiled and wooden variants, shimmer, echo chamber, tunnel, long
reverbs), A/B states and parameter locks. Moorer's early reflections and Dattorro's Progenitor reverb from the
Freeverb3 library (in the tree). JUCE 8.0.10+, CMake. Built here: LV2 (/usr/lib/lv2/RoomReverb.lv2), VST3
(/usr/lib/vst3/RoomReverb.vst3) and CLAP (/usr/lib/clap/RoomReverb.clap). No standalone upstream on Linux
(FORMATS VST3 AU LV2; Standalone only for iOS), so no default-audio question.

## Source

Tag v1.4.1 (2025-09-15), the latest release; its GitHub assets are binaries. Submodules at the commits the tag
records: Libs/JUCE 60a19f52 (on JUCE's master, 4 commits after tag 8.0.10: "CI: Always trigger a nightly build" and
other CI changes; `gh api repos/juce-framework/JUCE/compare/8.0.10...60a19f52`: ahead 4, behind 0), the commit's own
archive; Libs/clap-juce-extensions ea834dfd with its clap-libs/clap (df8f16c6) and clap-libs/clap-helpers
(7b53a685), the same two commits as the ysfx and element recipes. Freeverb3 (the parts Room Reverb uses) is in the
tree.

## Build choices

- **COPY_PLUGIN_AFTER_BUILD** is TRUE upstream: JUCE would copy every plugin into the build user's ~/.vst3, ~/.lv2
  and ~/.clap. A sed sets it FALSE.
- **JUCE 8.0.10 on musl/clang**: the four changes of the ysfx recipe (JUCE 8.0.6), which JUCE 9 makes itself:
  `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, JUCE's BSD branch for the language
  and region instead of glibc's _NL_ADDRESS_* keys, and the AudioPluginInstance short[][2] constructor that clang 19+
  rejects removed. Each sed is followed by a grep.
- CPU: no -march or SIMD flags. Freeverb3's fv3_config.h defines ENABLE_X86SIMD, but every inline-asm and SIMD block
  in the copy Room Reverb carries (utils.cpp: MXCSR, cpuid, x87 control word) is commented out; the DSP is plain C++.
- JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream: no network code.
- No test suite: `!check`.

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++17 -march=x86-64 -fsyntax-only`, against the repository's
alsa-lib, freetype, fontconfig and X11 headers): every Source/ file and the Freeverb3 sources compile with the
patched JUCE and stand-ins for the generated BinaryData.h and Config.h (juce_core, juce_gui_basics and
juce_audio_processors modules too). AboutDialog.cpp only lacked PROJECT_BUILD_TYPE, which the real Config.h
defines. One run of clang crashed (segfault) on HeaderSection.cpp with 12 jobs in parallel; alone it compiles.
Not checked: the plugin-client wrappers (they need JUCE's generated plugin defines), configure, linking, the build.

## AppStream add-on (files/org.fenriros.plugins.RoomReverb.metainfo.xml)

Extends the hosts that load LV2, VST3 or CLAP effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

- Room Reverb: GPL-3.0-or-later (LICENSE; the file headers say "either version 3 of the License, or (at your
  option) any later version").
- Freeverb3: GPL-2.0-or-later (Libs/Freeverb3/COPYING, AUTHORS).
- Open Sans Condensed Bold (compiled in): Apache-2.0 as Google Fonts shipped the condensed cut (later Open Sans
  releases are OFL-1.1); the tree has no licence file for it.
- The Steinberg "VST Compatible" logo is compiled into the about dialog (README: "VST is a trademark of Steinberg");
  its use follows Steinberg's VST logo usage guidelines, a trademark matter, not a licence of the code.
- JUCE 8: AGPL-3.0 (the open-source option); its VST3 SDK copy: Steinberg's licence or GPL-3.0, taken as GPL-3.0;
  LV2 headers ISC; zlib, libpng, jpeglib (Zlib, Libpng, IJG); HarfBuzz MIT, SheenBidi Apache-2.0. clap,
  clap-helpers, clap-juce-extensions: MIT.

## History (newest first)

- 1.4.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
