# ripplerx

RipplerX (tilr, tiagolr/ripplerx): a physically modelled (modal) percussion synthesizer with two resonators (string,
beam, square, membrane, drumhead, plate, marimba, open and closed tube), a mallet and noise exciter, an audio input
that excites the resonators, and MTS-ESP microtuning. A port of the author's Rippler2 JSFX. JUCE 8, CMake. Built
here: the standalone program (/usr/bin/RipplerX), the LV2 plugin (/usr/lib/lv2/RipplerX.lv2) and the VST3 plugin
(/usr/lib/vst3/RipplerX.vst3).

## Source

Release v1.5.20 (2026-12-01, the latest). Upstream's release has only binaries; the recipe takes the tag's archive
and the two git submodules at the commits the v1.5.20 tag records: libs/JUCE at dabd5ad (JUCE 8.0.17) and
libs/MTS-ESP at 2d7c013. Nothing is downloaded at build time.

## Formats

Upstream builds VST3, LV2 and Standalone (AU on macOS). **No CLAP**: upstream does not build one (its README waits
for JUCE's own CLAP support; docs/audio-plugins.md's "LV2/VST3/CLAP" was wrong). Adding clap-juce-extensions would
be a change of upstream's plugin set, not done here. No VST2.

## Build choices

- `COPY_PLUGIN_AFTER_BUILD TRUE` → FALSE (sed + grep): otherwise the build copies the plugins into the builder's
  ~/.vst3 and ~/.lv2.
- **LTO**: upstream links JUCE's `juce_recommended_lto_flags` (-flto in Release). Left as upstream (as dexed); if
  the link fails or the plugin crashes, remove it from target_link_libraries with a sed.
- **musl**: JUCE 8.0.17 handles it (<execinfo.h> with __has_include, stat64 and nl_langinfo keys only with
  __GLIBC__): checked 2027-01-02 with `clang++ -fsyntax-only -march=x86-64` of juce_core.cpp and the
  juce_audio_processors headers on FenrirOS (musl, libc++): no errors. RipplerX's own files were not compiled (the
  host has no X11/ALSA headers for JUCE's GUI modules).
- **CPU**: no intrinsics or -march flags in RipplerX; JUCE uses SSE2 only. Plain -march=x86-64.
- JUCE_WEB_BROWSER=0 and JUCE_USE_CURL=0 upstream; JUCE_JACK stays off (JUCE's default).

## Default audio (standalone)

JUCE's StandaloneFilterWindow. With JUCE_JACK off, ALSA (PCM devices) is the default device type, and its list puts
"default" first for output and input (juce_ALSA_linux.cpp). ALSA's "default" is PipeWire, so RipplerX plays to the
desktop's default output, and its "Sidechain" input (the audio in, on by default in the bus layout) reads the
default input. JUCE mutes audio input at the first start ("Mute audio input", against feedback through speakers);
the user unmutes it in Options → Audio/MIDI Settings to use the audio in. MIDI inputs are ticked there once. Nothing
to change in the package.

## Desktop entry (files/ripplerx.desktop)

Upstream ships none. Written here: Name=RipplerX, GenericName=Percussion Synthesizer, Exec=RipplerX, Icon=ripplerx
(doc/logo.png, 200×98, not square: /usr/share/pixmaps), Categories=AudioVideo;Audio;Music;Midi;, Keywords with
percussion, drums, physical modelling, modal, bells, marimba.

## AppStream add-on (files/org.fenriros.plugins.RipplerX.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (Carla Rack/Patchbay), `org.zrythm.Zrythm` (Gjallar) and `org.rncbc.qtractor`:
they load LV2/VST3 instruments. Not Audacity (an instrument).

## Licences

- RipplerX: GPL-3.0 (LICENSE; the README's badge says GPL-3.0). No file says "or later" (the few headers say only
  "Copyright 2025 tilr"), so GPL-3.0-only.
- JUCE 8.0.17: AGPL-3.0 (its open-source option), so the binaries as distributed are under AGPL-3.0 too (GPL-3.0
  section 13). JUCE's bundled code: VST3 SDK (MIT), LV2 SDK (ISC), HarfBuzz (MIT), SheenBidi (Apache-2.0), zlib
  (Zlib), libpng (Libpng), libjpeg (IJG), FLAC and Ogg Vorbis (BSD-3-Clause). MTS-ESP client: 0BSD.
- Compiled in (resources/): Ubuntu Medium (Canonical, "Licensed under the Ubuntu Font Licence 1.0", stated in the
  font: Ubuntu-font-1.0); the factory presets and the short mallet samples (resources/samples/*.flac) are in the
  GPL-3.0 repository with no licence of their own.
- The licence files are installed in /usr/share/licenses/ripplerx/.

## History (newest first)

- 1.5.20 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
