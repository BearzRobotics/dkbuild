# cloudreverb

CloudReverb (xunil-cloud / BensonC): an algorithmic reverb, Valdemar Erlingsson's Cloud Seed (a Windows-only C#
plugin, docs/audio-plugins.md's `cloudseed` row) rewritten with JUCE so it runs on Linux: input filters, early
diffusion, multitap delay, late reverb lines with modulation, EQ. Stereo effect. JUCE 8.0.8, CMake. Built here:
LV2 (/usr/lib/lv2/CloudReverb.lv2, URI http://github.com/xunil-cloud/CloudReverb), VST3
(/usr/lib/vst3/CloudReverb.vst3) and the standalone program /usr/bin/cloudreverb with a desktop entry. aether is
another Cloud Seed port (LV2 only, its own interface).

## Source

Tag v0.5 (2026-04-14), the latest release; its GitHub assets are binaries (their Linux zip holds the LV2, VST3 and
the standalone). The tag's one submodule, JUCE, records d6181bde, which is JUCE's tag 8.0.8: the tag archive is the
source. concurrentqueue (one header) is in the tree.

## Build choices

- **JUCE 8.0.8 on musl/clang**: the four changes of the ysfx recipe (JUCE 8.0.6), which JUCE 9 makes itself:
  `<execinfo.h>` only where it exists (and "no stack trace" instead of frames), plain `stat` instead of glibc's
  `stat64`, JUCE's BSD branch for the language and region instead of glibc's _NL_ADDRESS_* keys, and the
  AudioPluginInstance short[][2] constructor that clang 19+ rejects removed. Each sed is followed by a grep.
- **Formats**: upstream's list; AU is macOS only. No CLAP upstream (no clap-juce-extensions in the tree).
- **Standalone installed** as /usr/bin/cloudreverb (upstream's binary name is CloudReverb; the lower-case package
  name keeps /usr/bin consistent with the desktop entry). JUCE's standalone keeps its settings by the plugin name,
  not the file name, so the rename changes nothing else. Desktop entry written here (files/cloudreverb.desktop; no
  icon upstream, so the theme's audio-card).
- CPU: no -march or SIMD flags (JUCE's own SSE is baseline). JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream: no
  network code.
- No test suite (upstream's CI only runs pluginval): `!check`.

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++17 -march=x86-64 -fsyntax-only`, against the repository's
alsa-lib, freetype, fontconfig and X11 headers): JUCE 8.0.8's juce_core stops at `<execinfo.h>` before the changes;
after them the eleven JUCE modules the plugin uses and every plugin/ and audio_engine/ source compile (with a
stand-in BinaryData.h for the generated one). Not checked: the VST3, LV2 and Standalone wrappers (they need JUCE's
generated plugin defines), configure (juceaide), linking, the build itself.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. CloudReverb does not set JUCE_JACK (JUCE 8 defaults it to 0), so ALSA is the only
device type, and JUCE's ALSA type lists "default" first (juce_ALSA_linux.cpp): PipeWire's default sink and source
through its ALSA plugin, with no saved settings. As an effect with an input, JUCE starts with the input muted ("Mute
audio input", against feedback through the speakers): the output plays and the input is not used until the user
unticks it, which is the outputs-only rule with no change. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.CloudReverb.metainfo.xml)

Extends the hosts that load LV2 or VST3 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

- CloudReverb: GPL-3.0 (LICENSE; the sources carry no "or later" notice: GPL-3.0-only). Its audio_engine/ is Cloud
  Seed's C++ DSP (MIT, Valdemar Erlingsson; credited in the README, no notice in the files), with Olivier Gay's
  SHA-256 (BSD-3-Clause, Utils/Sha256.h).
- concurrentqueue: Simplified BSD or Boost (concurrentqueue/LICENSE.md).
- Pragati Narrow font (resources/, compiled in): SIL OFL 1.1 (Google Fonts); the tree has no licence file for it.
- JUCE 8: AGPL-3.0 (the open-source option). Its VST3 SDK in 8.0.8: Steinberg's licence or GPL-3.0, taken as
  GPL-3.0; LV2 headers ISC; zlib, libpng, jpeglib (Zlib, Libpng, IJG); HarfBuzz (MIT) and SheenBidi (Apache-2.0).

## History (newest first)

- 0.5 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
