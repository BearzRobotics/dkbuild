# time12

TIME-12 (tiagolr, "tilr"): a delay-time modulator in the manner of GrossBeat and ShaperBox: drawn envelopes
move the read position of a delay line for stutter, tape stop, scratch, reverse and glitch effects (12 patterns
switched by MIDI notes, paint mode, sequencer, randomiser, audio-transient triggering). JUCE (8.0.7), CMake. Built here: the LV2 (`/usr/lib/lv2/TIME-12.lv2`, URI
`https://github.com/tiagolr/time12`) and VST3 (`/usr/lib/vst3/TIME-12.vst3`) plugins. One of tiagolr's JUCE plugins
packaged together (batch 22 of docs/audio-plugins.md: reevr, gate12, time12, filtr, qdelay, sirial share the
layout).

## Source

Release v1.2.3 (2026-01-11, the latest; GitHub tiagolr/time12). The tag archive, plus its one git submodule,
libs/JUCE, at the commit the tag records (10a5896, JUCE's tag 8.0.7), from JUCE's tag archive (same commit). Nothing is downloaded at build time.

## Decisions

- **Formats: LV2 and VST3, no standalone.** Upstream's release workflow configures with `-DBUILD_STANDALONE=OFF`
  on every platform and ships LV2 and VST3 (and AU on macOS); the recipe builds what upstream distributes. So there
  is no program and no desktop file, and no default-audio question (a host does the audio).
- **COPY_PLUGIN_AFTER_BUILD** TRUE upstream would copy the plugins into the builder's $HOME after each build: set to
  FALSE (sed + grep); the install step copies the artefacts (JUCE's plugin targets have no install rules).
- **musl** (JUCE 8.0.7 predates JUCE's own musl fixes of 8.0.17): the same changes as the stochas and proteus recipes:
  `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the glibc-only `_NL_ADDRESS_*`
  locale keys replaced by JUCE's BSD branch ($LANG), and the AudioPluginInstance template constructor that clang 19+ rejects removed.
- **libc++**: src/dsp/Delay.cpp calls std::fill with only <cmath> and <vector> included; libstdc++'s <vector>
  gives it, libc++'s does not (`no member named 'fill' in namespace 'std'` in the syntax check): a sed adds
  `#include <algorithm>`, with a grep.
- **CPU flags**: none to remove (upstream and JUCE add no -march/-msse).
- **LTO**: upstream links `juce_recommended_lto_flags` (-flto in Release); left as upstream (as dexed, stochas,
  proteus). If the link fails, drop that line from CMakeLists.txt's target_link_libraries with a sed.
- **VST2/AU/AAX**: not built (upstream lists none on Linux; VST2 needs Steinberg's withdrawn SDK).
- **Tests**: upstream has none (`!check`). test.toml runs the LV2 effect over a sine in ffmpeg's lv2 filter and
  loads both plugins with Carla's scanner.

## Checked without a build (2027-01-02)

On this host (clang 23.1.8, musl, libc++, `-march=x86-64 -fsyntax-only`, the X11/ALSA/FreeType/fontconfig -devel
headers from repo/ extracted into a scratch directory): JUCE 8.0.7's modules after the seds, and TIME-12's own sources
against a hand-written JuceHeader.h (the generated one is made at build time). Results are in the batch report. Not
checked: code generation, linking (LTO), the LV2 .ttl generation (juce_lv2_helper loads the built plugin at build
time), running it.

## AppStream add-on (files/org.fenriros.plugins.TIME12.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (LMMS 1.2.2 hosts LV2/VST3 through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar) and `org.audacityteam.Audacity` (Audacity 4 loads LV2 and VST3 effects, MIDI-switched patterns need a MIDI-capable host).

## Content

Factory presets are compiled into the plugin (src/Presets.h).

## Licences

- TIME-12: GPL-3.0 (LICENSE; its files carry "Copyright tilr" and no "or later": GPL-3.0-only).
- JUCE 8.0.7: AGPL-3.0 (its open-source option), so the plugins as distributed are under AGPL-3.0 as well. Its VST3
  SDK is dual Steinberg proprietary / GPL-3.0 (taken under GPL-3.0); LV2 SDK parts (lilv, serd, sord, sratom): ISC; zlib: Zlib; pnglib: Libpng; jpeglib: IJG; FLAC, Ogg
  Vorbis: BSD-3-Clause.
- resources/Ubuntu-Medium.ttf (compiled in): Ubuntu Font Licence 1.0 (the licence text is not in the tree).
- Installed: LICENSE, JUCE's LICENSE.md, the VST3 SDK's LICENSE.txt.

## History (newest first)

- 1.2.3 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
