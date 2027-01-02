# helio

Helio (helio-fm/helio-sequencer): a music sequencer for composing with MIDI: piano roll, pattern view, chords,
scales, arpeggiators, microtonal temperaments, version control of projects. It plays through its own instruments
(a default synth and a SoundFont player for sf2/sfz) and hosts LV2, VST3 and VST (2) instrument plugins. JUCE
(bundled, helio's own fork of JUCE 7.0.2), Projucer-generated Makefile. One program, `/usr/bin/helio`.

## Source

Tag 3.18 (2026-09-11; the latest). Upstream tags releases and publishes binaries on helio.fm, with no GitHub
release object; the tag is the release. The tag archive has two empty submodule folders, pinned as their own
sources at the commits the tag records:

- ThirdParty/JUCE: github.com/helio-fm/JUCE d504fdd2 (2026-06-09, "Linux: bring back non-native file choosers"),
  helio's fork of JUCE 7.0.2. It differs from upstream JUCE in a few places (for example VST2 hosting through the
  VeSTige header instead of Steinberg's VST2 SDK), so upstream JUCE cannot replace it.
- ThirdParty/HopscotchMap: Tessil/hopscotch-map d1b6779e (header-only; not packaged in the tree).

ThirdParty/ASIO holds only a Windows download script. Nothing is downloaded at build time. BinaryData.cpp (icons,
metronome samples, translations, JSON configs) is committed pre-generated in Projects/Projucer/JuceLibraryCode.

## Build

Projects/LinuxMakefile/Makefile, CONFIG=Release64, as upstream's CI (.travis.yml) does (`make all`; its `strip` is
left to dkbuild). No CMake build exists.

## Decisions and source edits (setup script)

- **-flto removed** from the release configuration: our flags decide optimisation, and LTO objects need a linker
  that reads LLVM bitcode (the build root links with mold). -O3 stays. The Makefile has no -march/-msse flags.
- **musl**: JUCE's crash-handler backtrace uses <execinfo.h> (only where the header exists now); JUCE's
  getUserLanguage/Region take JUCE's BSD path without glibc; -D_LARGEFILE64_SOURCE for stat64 (CPPFLAGS). The same
  edits as the odin2 recipe (JUCE 6.1) and helm-synth.
- **libc++ / clang**: <type_traits> added to juce_StandardHeader.h (std::alignment_of); the unused template
  constructor of AudioPluginInstance deleted (clang 19+ rejects it); the VST3 SDK's <stdatomic.h> use replaced by
  __atomic_add_fetch.
- **Desktop file name**: upstream's Helio.desktop is installed as fm.helio.Workstation.desktop, the id of upstream's
  metainfo (which has no <launchable>), so the desktop entry and the AppStream component share one id.
- **Tests**: `!check`. Upstream's unit tests (CONFIG=Tests, JUCE_UNIT_TESTS) are compiled into the GUI program and
  run when its window starts; the sandbox has no display.

Checked on 2027-01-02: the setup script runs clean on the unpacked sources (every grep/test passes);
`clang++ -std=c++17 -march=x86-64 -fsyntax-only` on Helio's UnityBuild.cpp (all of Helio's own code) and on the
JUCE modules that need no X11/ALSA headers (the host has none) after the seds: no errors in UnityBuild.cpp,
juce_core, juce_audio_basics, juce_audio_formats, juce_data_structures and the LV2 libraries (before the seds,
UnityBuild.cpp failed on std::alignment_of and the AudioPluginInstance constructor). juce_audio_processors,
juce_audio_devices, juce_events, juce_graphics, juce_gui_* and juce_opengl were not checked (they need the X11,
ALSA and GL headers). The whole build has not been tried.

## Default audio output

AudioCore::autodetectAudioDeviceSetup() calls `deviceManager.initialise(0, 2, nullptr, true)` on first start (no
saved settings): no inputs, two outputs, the default device type and device. JUCE 7's device types on Linux are, in
order, ALSA (the PCM-device type, not "ALSA HW") and JACK; the ALSA type lists "default" first and returns it as the
default device (juce_linux_ALSA.cpp, getDefaultDeviceIndex: index of "default"). ALSA's "default" is PipeWire, so
Helio plays to the desktop's default output. JACK (PipeWire's libjack, opened with dlopen) is the other choice in
its audio settings; JUCE's JACK device connects to the physical ports it finds, not fixed `system:*` names. Helio
records no audio. MIDI: JUCE's ALSA sequencer ports. Nothing to change in the package.

## Catalog id (for add-ons)

The catalog id is `fm.helio.Workstation` (the desktop file name above). Add-ons that could extend it later:

- LV2 and VST3 instrument packs (Helio is a MIDI sequencer: it hosts instruments; effects load too, as plugins
  on a track's instrument chain). Helio's plugin scan uses JUCE's default search paths (/usr/lib/lv2, /usr/lib/vst3,
  ~/.lv2, ~/.vst3) or a folder the user picks.
- Soundfont packs (sf2, sfz): its built-in SoundFont Player loads a file the user picks; the `soundfont-*` packages'
  metainfo could add `<extends>fm.helio.Workstation</extends>`.

Not done here (other recipes are not edited in this batch).

## Licences

- Helio: GPL-3.0-or-later (LICENSE, file headers "version 3 ... or any later version"). The built-in SoundFont
  player is based on SFZero (MIT). App icon by Valery Davletbaev: CC-BY-4.0; other icons from icon fonts:
  OFL-1.1 and CC-BY-4.0; documentation, translations and logos: CC-BY-4.0 (README).
- JUCE 7 (helio's fork): the GPL-3.0 option of JUCE 7's dual licence (GPL-3.0-only); juce_audio_basics,
  juce_audio_devices, juce_core and juce_events: ISC. Bundled inside JUCE: VST3 SDK (GPL-3.0 option of its dual
  licence), LV2 SDK (lilv, serd, sord, sratom: ISC), VeSTige header (GPL-2.0-or-later), FLAC and Ogg Vorbis
  (BSD-3-Clause), zlib (Zlib), libjpeg (IJG), libpng (Libpng).
- hopscotch-map: MIT.

## History (newest first)

- 3.18 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
