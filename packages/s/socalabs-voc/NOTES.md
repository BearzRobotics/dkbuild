# socalabs-voc

Socalabs Voc (Roland Rabien, FigBug/Voc; LGPL-2.1): a vocal synthesizer. It models the throat and mouth (glottis and
vocal tract, from Neil Thapen's Pink Trombone through Paul Batchelor's "voc") and sings the notes played on a MIDI
keyboard; tongue position, tenseness, breathiness and the like are parameters. docs/audio-plugins.md lists it as a
"vocoder": it is not one (it takes no audio input; JucePlugin_PreferredChannelConfigurations={0,1}, IS_SYNTH). It is
a singing-voice instrument. JUCE 9, Gin, CMake. Built here: the standalone program (/usr/bin/Voc), LV2
(/usr/lib/lv2/Voc.lv2, URI https://socalabs.com/voc/), VST3 (/usr/lib/vst3/Voc.vst3) and CLAP (/usr/lib/clap/Voc.clap).

## Source: the plugin's own tag counts as the release

Socalabs keeps each plugin in its own repository and tags it there; Voc has GitHub release objects up to v1.1.10
(2026-08-18) and a later tag v1.1.11 (2026-10-07, "Bump to 1.1.11 to ship the gin shutdown race fix") without one.
The maintainer's decision (2027-01-01): a Socalabs plugin is pinned to its own latest tag, and that tag is the
release, not a snapshot. So v1.1.11.

The tag archive has empty submodule directories; the recipe lists each submodule at the commit the tag records:
JUCE f8f88641 (JUCE's tag 9.0.0), Gin c983c0db, clap-juce-extensions 26bab6be with its own clap 29ffcc27 and
clap-helpers a61bcdf0. Left out: modules/drowaudio (no CMake target or source uses it) and modules/plugin_sdk (see
VST2). Nothing is downloaded at build time.

## Build choices

- **No VST2** (licence): upstream's VST2 build uses modules/plugin_sdk/vstsdk2.4, a copy of Steinberg's VST2 SDK,
  whose licence agreement does not allow redistribution. The Linux format list loses `VST` and its install rule
  (sed + test). Ardour, Carla, LMMS (through Carla) and Gjallar load LV2/VST3/CLAP, so no host loses it.
- **Update and news checkers off** (Gin's own `withoutUpdateChecker()`/`withoutNewsChecker()`, one sed): when the
  editor opens (once a day), Gin sends the plugin version, the host's name, the CPU architecture and the
  distribution's name from /etc/os-release to socalabs.com/updates.xml, and offers upstream's own download when a
  newer one exists; the news checker fetches upstream's blog feed. Packages are updated by apk, and nothing is sent
  without the user asking. **Maintainer's call**: remove that sed to keep them. The "crash reporter" launch in
  PluginProcessor.cpp does nothing on Linux (it only opens an app on macOS/Windows).
- JUCE_USE_CURL=1 (upstream) stays: JUCE's URL code links libcurl (curl-devel); with the checkers off nothing calls it
  on its own.
- MIPP (Gin's SIMD header) includes <execinfo.h> on every Linux: only where it exists now (sed + grep); backtrace()
  is compiled only with MIPP_ENABLE_BACKTRACE, which nothing defines.
- JUCE 9.0.0 handles musl itself (execinfo.h with __has_include, stat64 and the nl_langinfo keys only with
  __GLIBC__).
- CPU: no -march/-m flags upstream; MIPP picks its instruction set from the compiler's target (SSE2 at plain
  -march=x86-64); JUCE uses SSE2 only.
- JUCE_JACK is not set upstream (JUCE's default 0): the standalone has ALSA only. Left so.

Checked on the host (musl, clang, libc++, -march=x86-64, -std=c++20): after the seds, JUCE 9's juce_core,
juce_audio_basics, juce_events, juce_data_structures and Gin's gin_dsp and gin_simd pass `clang++ -fsyntax-only`;
voc's C files pass `clang -fsyntax-only`. The GUI modules could not be checked (no X11 headers on the host).

## Default audio (standalone)

JUCE's standalone window with the ALSA device type only; JUCE's ALSA type lists "default" first, and ALSA's default
is PipeWire, so Voc plays to the desktop's default output with no change. It has no audio input. MIDI inputs are not
opened automatically on Linux: the user ticks the keyboard once in Options → Audio/MIDI Settings (saved).

## Desktop entry (files/socalabs-voc.desktop)

Upstream ships none. Name=Voc, GenericName=Vocal Synthesizer, Exec=Voc, Icon=audio-x-generic (upstream's only image,
plugin/Resources/logo.png, is a 200×30 wordmark, not an icon), Categories=AudioVideo;Audio;Music;Midi;,
Keywords voice, vocals, singing, vocal synthesizer, synthesizer, formant, vocal tract, pink trombone, MIDI.

## AppStream add-on (files/org.fenriros.plugins.SocalabsVoc.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` and `org.zrythm.Zrythm` (Gjallar): hosts that load instruments. Not Audacity
(effects only).

## Licences

- Voc: LGPL-2.1 (LICENSE); the voc DSP code carries Neil Thapen's MIT notice (Pink Trombone).
- JUCE 9.0.0: AGPL-3.0 (its open-source option), so the binaries as distributed are under AGPL-3.0 (LGPL-2.1
  allows relicensing to GPL, which AGPL-3.0 section 13 combines with). JUCE's VST3 SDK: MIT; code JUCE compiles in:
  zlib (Zlib), libpng (Libpng), libjpeg (IJG), Ogg Vorbis (BSD-3-Clause).
- Gin: BSD-3-Clause; in it: muParser, AudioFilter, avir, MIPP (MIT), Secret Rabbit Code and bsdiff (BSD-2-Clause).
- clap, clap-helpers, clap-juce-extensions: MIT.
- Licence files are in /usr/share/licenses/socalabs-voc/.

## History (newest first)

- 1.1.11 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
