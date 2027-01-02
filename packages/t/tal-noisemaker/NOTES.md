# tal-noisemaker

TAL-NoiseMaker (Patrick Kunz, Togu Audio Line): a virtual analog synthesizer (3 oscillators, noise, filters, 2 LFOs,
envelopes, effects), the old open-source version as ported by DISTRHO in DISTRHO-Ports' "legacy" ports on JUCE
5.1.2. Plugin formats only: LV2 (/usr/lib/lv2/TAL-NoiseMaker.lv2) and VST2 (/usr/lib/vst/TAL-NoiseMaker.so, built with
JUCE's own VST interface header, no Steinberg SDK). The legacy ports offer no VST3 and no standalone program.

## Source, and why a recipe of its own

DISTRHO-Ports tag 2021-03-15 (the latest release), the same archive and sha256 as vitalium. `-Dplugins=tal-noisemaker`
selects the port (ports-legacy/tal-noisemaker), and the build step builds only its two targets
(ports-legacy/TAL-NoiseMaker.lv2, ports-legacy/TAL-NoiseMaker.so); `meson install --no-rebuild` installs them.

A separate recipe rather than a subpackage of vitalium (the maintainer, 2027-01-01: users pick them separately; one
recipe with a subpackage was allowed): the two share no compiled code. Vitalium is built on DISTRHO's JUCE 6.0.7
(libs/juce-current), TAL-NoiseMaker on JUCE 5.1.2 (libs/juce-legacy), so one build would compile two JUCEs, a fix to
one plugin would rebuild both, and neither recipe needs the other's source changes. Only the meson setup and the
archive are shared.

## Source changes (setup script, each with a check; JUCE's files are CRLF)

The same musl/libc++/clang fixes as vitalium, applied to libs/juce-legacy (the line texts differ slightly):
<execinfo.h> only where it exists; `struct stat64` only with glibc; getUserLanguage/getUserRegion without the
glibc-only _NL_IDENTIFICATION_* keys; the unused AudioPluginInstance template constructor clang 19+ rejects removed;
CXXFLAGS `-include type_traits` (std::result_of in juce_WaveShaper.h). One more: juce_freetype_Fonts.cpp declares
FT_Outline's contours and tags as `short*`/`char*`, which FreeType 2.13 made unsigned: `const auto*`, as later JUCE does.

Checked (2027-01-01, no package build) with clang 23.1.8, libc++ and the -devel headers from repo/ (FreeType 2.15): the
JUCE 5 modules, TalComponent.cpp, TalCore.cpp, Engine/Lfo.cpp and JucePluginMain/JucePluginUtils for LV2 and VST2
pass `clang++ -fsyntax-only` with the meson flags (-std=gnu++11, -ffast-math, -Wall, -Werror=deprecated-declarations)
after the changes (before: execinfo.h, the AudioPluginInstance error, result_of, the FreeType types). `meson setup
-Dplugins=tal-noisemaker` defined the two targets. Not checked: code generation, linking, the LV2 .ttl generation (it
loads the built plugin at build time), running it.

CPU: no intrinsics in the port; DISTRHO's `optimizations` flags (-mtune=generic -msse -msse2 -mfpmath=sse) are in
the x86-64 baseline.

## Presets

- The factory programs compiled into the plugin (source/ProgramChunk.h, Patrick Kunz's, under the file's GPL 2
  notice) are kept: they are part of the program.
- The "Noise4U" LV2 preset bank (static-lv2-ttl/TAL-NoiseMaker-Noise4U.lv2, 91 presets, in the tree since DISTRHO's
  initial push of 2014) states no licence or author's permission: removed in the install step. Maintainer's call if
  its licence is found.

## AppStream add-on (files/org.fenriros.plugins.TALNoiseMaker.metainfo.xml)

Extends `ardour9` (Ardour loads LV2 and Linux VST2) and `carla` (Carla loads both). And `lmms`: LMMS (1.2.2 built with Carla: its Carla Rack and Carla Patchbay instruments host LV2, VST2 and VST3 plugins).

## Licences (maintainer's attention)

- TAL-NoiseMaker: 68 of its files carry TAL's notice "may be licensed under the terms of the GNU General Public
  License Version 2" (no "or later": GPL-2.0-only); 4 (TalCore.*, TalComponent.h, includes.h: a JUCE template header) say "version 2, or (at your
  option) any later version"; 7 have no notice (TalComponent.cpp, Engine/Lfo.*, a few engine headers).
- JUCE 5.1.2 (libs/juce-legacy): juce_core ISC, the other modules GPL-3.0 (JUCE 5's open-source option). Bundled:
  zlib, pnglib (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- **GPL-2.0-only code linked with GPL-3.0 JUCE is, read strictly, an incompatible combination.** DISTRHO has
  distributed it this way since 2014 (and distributions have packaged DISTRHO-Ports), but the maintainer should
  decide whether to ship it.
- Installed: the GPL 2 (doc/GPL.txt), the GPL 3 (from ports/swankyamp/LICENSE) and pnglib's licence.

## Licence decision

68 of its files are GPL-2.0-only and it links JUCE 5 (GPL-3.0); read strictly the two are incompatible. DISTRHO has
shipped it so since 2014 and distributions carry it. The maintainer decided to ship it (2027-01-01: "ship
TAL-NoiseMaker, move it to packages").

## History (newest first)

- 2021.03.15 r1 (2027-01-01, the maintainer: TAL-NoiseMaker from DISTRHO-Ports): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
