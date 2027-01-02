# stochas

Stochas (the Surge Synth Team; originally Andrew Shakinovsky's commercial plugin, open-sourced): a step sequencer
in which every step has a probability, with chains, polyrhythms, scales, MIDI mapping and randomisation. JUCE 8.0.6
(bundled), CMake. Built here: the standalone program (`/usr/bin/Stochas`) and the LV2, VST3 and CLAP plugins. It
takes MIDI in and sends MIDI notes out (a MIDI effect; the plugin has no audio of its own).

## Source

Release v1.4.0 (2026-11-19, the latest; GitHub surge-synthesizer/stochas). The release asset
stochas-source-bd4e22c.tar.gz (25.6 MB) is the git tree with its submodules: JUCE 8.0.6, clap-juce-extensions (with
clap and clap-helpers) and sst-plugininfra (not used by the build). Its sha256 matches upstream's
artifact_sha256sum.txt. Entries have no top directory, so $srcdir is /build. Nothing is downloaded at build time.

## Decisions

- **LV2 added** (upstream builds VST3, AU and Standalone through JUCE, plus CLAP): JUCE 8 builds LV2 from the same
  code (its LV2 wrapper declares MIDI in and out for a MIDI effect), and Ardour, Qtractor and Carla load it. JUCE
  needs an LV2 URI and upstream sets no company website to derive one from, so the recipe names it
  `https://surge-synthesizer.github.io/lv2/stochas`, the pattern of the same team's Surge XT
  (`.../lv2/surge-xt`). **Maintainer's call**: if upstream ever adds LV2 with another URI, sessions saved with this
  one will not find the plugin. Drop the two-line sed to ship without LV2. JUCE runs juce_lv2_helper at build time
  to write the .ttl files; the install step checks that manifest.ttl exists.
- **Version string**: cmake/versiontools.cmake asks git for branch and commit; the archive is no checkout (without
  git: "git-not-present"; with git: empty answers that break its if()). Git is used only in a checkout, otherwise
  branch "HEAD" and commit bd4e22c, which is what upstream's own release build (a detached tag checkout) writes:
  the About box says 1.4.0.HEAD.bd4e22c. STOCHAS_VERSION=1.4.0 is passed as upstream's release build does
  (the CMake default is 1.3.10).
- **musl**: JUCE 8.0.6 predates JUCE's own musl fixes (8.0.17). The same changes as the proteus and vaporizer2
  recipes: `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the glibc-only
  `_NL_ADDRESS_*` locale keys replaced by JUCE's BSD branch ($LANG), and the AudioPluginInstance template
  constructor that clang 19+ rejects removed. Checked on 2027-01-02 on this host (musl, libc++, clang,
  `-march=x86-64 -fsyntax-only`): juce_core fails before the seds (execinfo.h) and juce_core, juce_events,
  juce_data_structures, juce_audio_basics and juce_dsp compile after them. The GUI, ALSA/JACK and plugin-client
  modules and Stochas's own sources were not checked (no X11/ALSA headers on the host; JuceHeader.h is generated).
- **CPU flags**: none to remove (upstream, JUCE and clap-juce-extensions add no -march/-msse).
- **VST2/AU/AAX**: not built (VST2 needs Steinberg's withdrawn SDK; AU is macOS; AAX needs Avid's SDK).
- **Desktop entry**: upstream ships none (its Linux archive is bare artefacts). files/stochas.desktop
  (Categories AudioVideo;Audio;Midi;Sequencer; search words: sequencer, step sequencer, midi, drums, drum machine,
  arpeggiator, random, generative, music) and the 512x512 image/app_logo_512.png as the `stochas` icon.
- **Tests**: upstream has none (`!check`). test.toml loads the LV2 and VST3 plugins with Carla's scanner (ffmpeg's
  lv2 filter needs audio ports; Stochas has none to speak of).

## Default audio and MIDI

The standalone is JUCE's StandaloneFilterWindow (src/StandaloneSettings.cpp only adds MIDI clock/transport
options). JUCE lists device types ALSA, JACK; ALSA (the PCM type) is the default and its list puts "default" first
(juce_ALSA_linux.cpp), so the audio output is ALSA's "default", which is PipeWire. Nothing to change. Stochas makes
no sound itself: it sends MIDI. JUCE's standalone does not open MIDI devices on its own on Linux
(shouldAutoOpenMidiDevices is false outside iOS/Android): the user picks the MIDI output (a synth such as Qsynth or
Surge XT) and any MIDI input in the Options dialog. No hw:0 or system:* names anywhere.

## AppStream

- Add-on files/org.fenriros.plugins.Stochas.metainfo.xml: extends `ardour9`, `carla`, `lmms` (LMMS 1.2.2 hosts it
  through its Carla rack, where it can drive a synth in the same rack), `org.rncbc.qtractor` and
  `org.zrythm.Zrythm` (Gjallar). Not Audacity: it is no audio effect.
- The standalone's catalog id is `stochas` (its desktop file name). Nothing extends Stochas itself: it hosts no
  plugins.

## Licences

- Stochas: GPL-3.0-only (COPYING; file headers "GPL v3", no "or later"). src/pcg_basic.c (PCG random): Apache-2.0.
- JUCE 8.0.6: AGPL-3.0 (its open-source option), so the programs and plugins as distributed are under AGPL-3.0 as
  well (GPL-3.0 section 13). Its VST3 SDK at this version is dual Steinberg proprietary / GPL-3.0 (taken under
  GPL-3.0); LV2 SDK parts (lilv, serd, sord, sratom): ISC; zlib: Zlib; pnglib: Libpng.
- clap-juce-extensions, clap, clap-helpers: MIT.

## History (newest first)

- 1.4.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
