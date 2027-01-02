# reevr

REEV-R (tiagolr, "tilr"): a convolution reverb whose send (pre) and volume (post) are shaped by drawn envelopes
(MSEG patterns: 12 patterns switched by MIDI notes, paint mode, sequencer, randomiser, audio-triggered envelopes),
with IR stretch, trim, reverse, attack/decay and EQ. Convolution by HiFi-LoFi's FFTConvolver (KlangFalter's engine,
committed in libs/FFTConvolver). JUCE 8.0.7, CMake. Built here: the LV2 (`/usr/lib/lv2/REEV-R.lv2`, URI
`https://github.com/tiagolr/reevr`) and VST3 (`/usr/lib/vst3/REEV-R.vst3`) plugins. One of tiagolr's JUCE plugins
packaged together (batch 22 of docs/audio-plugins.md): gate12, time12, filtr, qdelay, sirial use the same layout.

## Source

Release v1.4.0 (2026-01-22, the latest; GitHub tiagolr/reevr). The tag archive, plus its one git submodule,
libs/JUCE, at the commit the tag records (10a5896, JUCE's tag 8.0.7), from JUCE's tag archive (same commit).
FFTConvolver is committed in the tree. Nothing is downloaded at build time.

## Decisions

- **Formats: LV2 and VST3, no standalone.** Upstream's release workflow configures with `-DBUILD_STANDALONE=OFF`
  on every platform and ships LV2 and VST3 (and AU on macOS); the recipe builds what upstream distributes. So there
  is no program and no desktop file, and no default-audio question (a host does the audio).
- **COPY_PLUGIN_AFTER_BUILD** TRUE upstream would copy the plugins into the builder's $HOME after each build: set to
  FALSE (sed + grep); the install step copies the artefacts (JUCE's plugin targets have no install rules).
- **musl** (JUCE 8.0.7 predates JUCE's own musl fixes of 8.0.17): the same changes as the stochas and proteus
  recipes: `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the glibc-only
  `_NL_ADDRESS_*` locale keys replaced by JUCE's BSD branch ($LANG), and the AudioPluginInstance template
  constructor that clang 19+ rejects removed.
- **CPU flags**: none to remove. Upstream and JUCE add no -march/-msse; FFTConvolver's SSE code is compiled only
  with FFTCONVOLVER_USE_SSE, which nothing defines (it would be SSE1 anyway, in the baseline).
- **LTO**: upstream links `juce_recommended_lto_flags` (-flto in Release); left as upstream (as dexed, stochas,
  proteus). If the link fails, drop that line from CMakeLists.txt's target_link_libraries with a sed.
- **VST2/AU/AAX**: not built (upstream lists none on Linux; VST2 needs Steinberg's withdrawn SDK).
- **Tests**: upstream has none (`!check`). test.toml runs the LV2 effect over a sine in ffmpeg's lv2 filter and
  loads both plugins with Carla's scanner.

## Checked without a build (2027-01-02)

On this host (clang 23.1.8, musl, libc++, `-march=x86-64 -fsyntax-only`, the X11/ALSA/FreeType/fontconfig -devel
headers from repo/ extracted into a scratch directory): JUCE 8.0.7's modules after the seds, and REEV-R's own
sources against a hand-written JuceHeader.h (the generated one is made at build time). Results are in the batch
report. Not checked: code generation, linking (LTO), the LV2 .ttl generation (juce_lv2_helper loads the built
plugin at build time), running it.

## Content

- `resources/impulses/Hall Quad.flac`, the one IR (the plugin's default), and 11 factory presets
  (resources/presets/*.xml) are compiled into the plugin (JUCE binary data). More IRs are the user's own: the README
  points to free collections; the plugin's IR folder is chosen in its settings.
- **The IR's origin and licence are not stated** (the repository's GPL-3.0 LICENSE covers the tree; the README
  names no source for the file). Maintainer's attention; upstream ships it in every release.

## AppStream add-on (files/org.fenriros.plugins.REEVR.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (LMMS 1.2.2 hosts LV2/VST3 through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar) and `org.audacityteam.Audacity` (Audacity 4 loads LV2 and VST3 effects; REEV-R has
a dry/wet mix, so it works there, though its MIDI-switched patterns need a MIDI-capable host).

## Licences

- REEV-R: GPL-3.0 (LICENSE; its own files carry no notice and no "or later": GPL-3.0-only).
- FFTConvolver (libs/FFTConvolver, HiFi-LoFi): GPL-3.0-or-later (file headers).
- JUCE 8.0.7: AGPL-3.0 (its open-source option), so the plugins as distributed are under AGPL-3.0 as well (GPL-3.0
  section 13). Its VST3 SDK at this version is dual Steinberg proprietary / GPL-3.0 (taken under GPL-3.0); LV2 SDK
  parts (lilv, serd, sord, sratom): ISC; zlib: Zlib; pnglib: Libpng; jpeglib: IJG; FLAC, Ogg Vorbis: BSD-3-Clause.
- resources/Ubuntu-Medium.ttf (compiled in): Ubuntu Font Licence 1.0 (the licence text is not in the tree).
- Installed: LICENSE, JUCE's LICENSE.md, the VST3 SDK's LICENSE.txt.

## History (newest first)

- 1.4.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
