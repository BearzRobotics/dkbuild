# sg-323

SG-323 (Greybox Audio, Leo Minor): an emulation of the Ursa Major Stargate 323 digital reverb (1980s hardware), and
since 1.1.0 of the Stargate 626's programs, from the author's analysis of the unit's circuit logic, filters and
EPROM data: its eight programs, pre-delay, low/high frequency decay, the "vintage" quantization and the noise
floor. JUCE 9.0.7, CMake. Built here: LV2 (/usr/lib/lv2/SG-323.lv2, URI urn:com.greyboxaudio.sg-323), VST3
(/usr/lib/vst3/SG-323.vst3), CLAP (/usr/lib/clap/SG-323.clap, id com.greyboxaudio.sg-323) and the standalone program
/usr/bin/sg-323 with a desktop entry. The author also sells a commercial build; this GPL source is the full
version (upstream's IS_DEMO and DEVBUILD switches are commented out, not set).

## Source

Tag 1.3.0 (2026-12-08), the latest release; its only GitHub asset is the user manual (a one-page PDF, packaged in
/usr/share/doc/sg-323). Submodules at the commits the tag records: libs/JUCE ae9ad0d7, which is JUCE's tag 9.0.7
(the tag archive, as drumlabooh uses), and libs/clap-juce-extensions 1a1f7241 with its clap-libs/clap (195b42a0)
and clap-libs/clap-helpers (a380c978).

## Build choices

- **Formats**: upstream's list is VST3 AAX AU LV2 Standalone; JUCE builds only VST3, LV2 and Standalone on Linux
  (AAX and AU are dropped by JUCE's platform list). CLAP through clap-juce-extensions, as upstream.
- COPY_PLUGIN_AFTER_BUILD is FALSE upstream; no source edits.
- JUCE 9.0.7 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__). JUCE_WEB_BROWSER and JUCE_USE_CURL off upstream. The editor's link button opens the release notes
  page in the browser only when clicked.
- CPU: no -march or SIMD flags upstream.
- No test suite: `!check`.
- **Standalone installed** as /usr/bin/sg-323 (upstream's file is SG-323; the lower-case package name matches the
  desktop entry). Desktop entry written here (files/sg-323.desktop); the only image upstream is a logo inside the
  plugin, so the icon is the theme's audio-card.

- **libxi-devel / libxi**: JUCE 9 added XInput2 (JUCE_USE_XINPUT, on by default): juce_gui_basics includes
  <X11/extensions/XInput2.h> and opens libXi.so.6 with dlopen, beside the six X11 libraries every JUCE 6+ recipe
  lists. Found by the syntax check (juce_gui_basics.cpp stops at XInput2.h without libxi-devel's headers).

Checked on the host (clang 23.1.8, musl, libc++, `-std=c++17 -march=x86-64 -fsyntax-only`, JUCE 9.0.7 and the
repository's alsa-lib, freetype, fontconfig, X11 and libXi headers, with stand-ins for the generated JuceHeader.h
and BinaryData.h): src/PluginEditor.cpp, PluginProcessor.cpp, style.cpp and JUCE's juce_core, juce_gui_basics,
juce_audio_processors and juce_dsp compile. Not checked: clap-juce-extensions, configure, linking, the build.

## Default audio (standalone)

JUCE 9's StandaloneFilterWindow. SG-323 does not set JUCE_JACK (JUCE defaults it to 0), so ALSA is the only device
type, and JUCE's ALSA type lists "default" first: PipeWire's default sink and source through its ALSA plugin, with
no saved settings. As an effect with an input, JUCE starts with "Mute audio input" on (against feedback through the
speakers): the output plays and the input is not used until the user unticks it, which is the outputs-only rule
with no change. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.SG323.metainfo.xml)

Extends the hosts that load LV2, VST3 or CLAP effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

- SG-323: GPL-3.0 (LICENSE; the sources carry no notice, so GPL-3.0-only here).
- **src/roms.h** (222 KB, compiled in): tables read from the Stargate 323's EPROMs (delay addresses, gain and
  modulation tables, modulation rates), published by the author in the GPL source. The hardware maker's rights in
  that data are not stated anywhere; Arch Linux (extra, sg-323-vst3) and ALT Linux ship SG-323 1.3.0 under GPL-3.0
  as it is. Written here on the same basis; flagged for the maintainer (the same kind of question as gearmulator's
  ROMs, except that these tables are part of the source, not supplied by the user).
- JUCE 9: AGPL-3.0 (the open-source option); its VST3 SDK MIT; LV2 headers ISC; zlib, libpng, jpeglib (Zlib,
  Libpng, IJG); HarfBuzz MIT, SheenBidi Apache-2.0. clap, clap-helpers, clap-juce-extensions: MIT.

## History (newest first)

- 1.3.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: ship it with the Stargate 323 EPROM tables, as Arch does.
