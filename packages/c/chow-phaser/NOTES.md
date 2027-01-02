# chow-phaser

ChowPhaser (Jatin Chowdhury): a phaser effect after, "very loosely", the Schulte Compact Phasing "A". A feedback stage
(with "drive", "dirt" and "thrash" nonlinearities) and a modulation stage of 1 to 16 all-pass stages share one LFO
(depth, frequency, skew, ×10). Two plugins: ChowPhaserMono (mono in, stereo out) and ChowPhaserStereo (two channels
processed separately; Shift links the knobs). JUCE 6.0, CMake, foleys_gui_magic. Built here: VST3
(/usr/lib/vst3/ChowPhaserMono.vst3, ChowPhaserStereo.vst3) and the standalone programs /usr/bin/ChowPhaserMono and
/usr/bin/ChowPhaserStereo with desktop entries the recipe adds.

## Source

v1.1.1 (2021-04-23) is the latest release (the repository is quiet since). Its GitHub assets are installers, so the
tag's archive is used, with both git submodules at the commits the tag records, each a `source` entry with its
sha256: JUCE 99112cf7 (JUCE's tag 6.0.7) and foleys_gui_magic 9cab1a43 (Foleys' own repository). Nothing is
downloaded at build time.

## Formats

docs/audio-plugins.md lists ChowPhaser with LV2: the release has none. Its CMake builds AU, VST3 and Standalone
only; JUCE 6.0.7 has no LV2 wrapper (JUCE gained one in 7.0), and ChowPhaser has no CLAP build. LV2 would mean
moving the plugin to another JUCE (the LV2 porting project's fork or JUCE 7), a port rather than a packaging change:
not done. Hosts without VST3 (none of the ones the add-on extends) do not see it.

## Build choices

- **musl/libc++ (JUCE 6.0.7)**: the changes the vitalium recipe (JUCE 6.0.7) makes: `<execinfo.h>` only where it
  exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of glibc-only nl_langinfo keys,
  the unused AudioPluginInstance template constructor that clang 19+ rejects removed, `-include type_traits`
  (std::alignment_of in juce_AudioSampleBuffer.h). Each sed is followed by a grep.
- No network code; no CPU flags upstream.
- No test suite upstream: `!check`.
- No install rules upstream: the recipe copies the two VST3 bundles and the two standalones. Upstream has no icon or
  logo; the desktop entries use the theme's audio-card icon.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. Upstream builds without JUCE's JACK device type (JUCE_JACK defaults to 0 in JUCE 6),
so ALSA is the only one, and ALSA's "default" device is listed first (juce_linux_ALSA.cpp): PipeWire's default
source and sink through its ALSA plugin, with no change. No pipewire-libs rundep for that reason. As an effect with
an input, JUCE starts with the input muted ("Mute audio input", against feedback through speakers): the user unticks
it once. Not tested on a running system.

## Licences

ChowPhaser: BSD-3-Clause (LICENSE). JUCE 6.0.7 under its open-source option, GPL-3.0 (juce_core, juce_events,
juce_audio_basics and juce_audio_devices ISC), with the VST3 SDK (GPL-3.0 option), zlib (Zlib), libpng (Libpng),
jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause): the binaries as distributed are under GPL-3.0.

**foleys_gui_magic** at this commit carries Foleys' old "dual licence" (BSD-3-Clause "for non commercial projects",
a paid licence "to use this project in paid products"); Foleys relicensed the project to plain BSD-3-Clause on
2023-07-27 (commit 4f83f1e0), copyright "2019-2023". Written on the reading that the BSD-3-Clause terms apply
(ChowPhaser is free software, FenrirOS is no paid product); **maintainer's call**. The chow-tape-model NOTES.md has
the details. Licence files are in /usr/share/licenses/chow-phaser/.

## Add-on

files/org.fenriros.plugins.ChowPhaser.metainfo.xml extends ardour9, carla, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm (all load VST3; not LMMS, which loads no
VST3). The desktop files (chow-phaser-mono.desktop, chow-phaser-stereo.desktop) have
Keywords=phaser;phase;modulation;LFO;effect;guitar;ChowDSP;.

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the BSD-3-Clause reading of foleys_gui_magic is fine.
