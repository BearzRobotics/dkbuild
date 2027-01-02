# adlplug

ADLplug and OPNplug (Jean Pierre Cimalando): FM synthesizers that emulate the Yamaha sound chips of PC sound
cards and game consoles. ADLplug plays the OPL3 (YMF262: AdLib, Sound Blaster) through libADLMIDI, OPNplug the
OPN2 (YM2612: Sega Mega Drive/Genesis) through libOPNMIDI; both have an instrument editor, banks in the WOPL/WOPN
formats, several chip emulators to choose from and multi-chip polyphony. One tree, built twice
(`ADLplug_CHIP=OPL3` and `OPN2`). Built here, for each: the JACK program (/usr/bin/ADLplug, /usr/bin/OPNplug,
with NSM session support), the LV2 plugin (/usr/lib/lv2/ADLplug.lv2, OPNplug.lv2) and the VST2 plugin
(/usr/lib/vst/ADLplug.so, OPNplug.so), with upstream's desktop entries and icons.

## Source

Release v1.0.2 (2020-08), the latest; upstream has made no release since. The release asset ADLplug-1.0.2.tar.xz is the tag's tree with all its git
submodules: jpcima's fork of JUCE 5.4.1 (with an LV2 wrapper, from DISTRHO's JUCE), libADLMIDI, libOPNMIDI, fmt 5.2,
simpleini, folly (headers), wopl, wopn, nonlib (nsm.h), vst3sdk (not used on Linux).

## Build choices

- **Formats**: upstream's Linux defaults: LV2, VST2 and the JACK program. VST2 builds with JUCE's own VST interface
  header (VeSTige.h, GPL-2.0-or-later), no Steinberg SDK, as tal-noisemaker. VST3 is refused on Linux by
  upstream's CMake (this JUCE has no Linux VST3). With `ADLplug_Jack` on, upstream installs the JACK program
  (sources/jack_main.cc, a JACK client with its own window) instead of JUCE's standalone; kept.
- **fmt**: the bundled fmt 5.2 (ADLplug_USE_SYSTEM_FMT wants fmt 5.x; the tree's fmt is much newer). With libc++
  it takes std::basic_string_view even before C++17, also for its own fmt::char8_t, for which libc++ 19+ has no
  char_traits: new_program_editor.cc and program_name_editor.cc (fmt::u8string_view) failed to compile. The sed
  (with grep) makes fmt use std::string_view from C++17 only, as with the other standard libraries; ADLplug is C++11,
  so fmt uses its own string view type. Checked: those files and fmt's format.cc/posix.cc compile after it.
- **libOPNMIDI's NP2 emulator off** (`-DUSE_NP2_EMULATOR=OFF`, licence): it is cisc's fmgen (src/chips/np2,
  fmgen_readme.txt, Japanese). Its terms: free modification, embedding, distribution and use on condition that the
  origin is stated, that it is **distributed as free (of charge) software**, that changes are marked and the text is
  attached unchanged; and **embedding it in commercial software (shareware included) needs the author's prior
  agreement**. That is a non-free licence, incompatible with the GPL under which OPNplug is distributed. OPNplug keeps
  its other emulators (MAME YM2612, Nuked OPN2, GENS, Genesis Plus GX, MAME YM2608); the emulator list in the UI is
  built from what libOPNMIDI has (opn2_isEmulatorAvailable). **For the maintainer**: confirm the choice (the
  alternative is to ship it, as upstream's binaries do). libADLMIDI's emulators (DOSBox, Nuked, Opal, Java OPL) are
  all free; Opal is public domain (its LICENSE.txt quotes the author's statement).
- **CMake 4**: `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` (cmake_minimum_required 3.3 upstream, 3.2 in the chip
  libraries; cmake 4 refuses < 3.5), as the codec2 and biboumi recipes.
- **JUCE 5.4.1 on musl and libc++** (seds with greps, the same changes as the helm-synth and tal-noisemaker recipes):
  <execinfo.h> only where it exists; plain `stat` instead of `stat64` without glibc; the user's language and region
  from the environment without glibc's _NL_IDENTIFICATION_*; `<iterator>` in juce_StandardHeader.h
  (std::back_inserter in juce_AudioProcessorValueTreeState.h); the unused AudioPluginInstance template constructor
  that clang 19+ rejects removed. The fork already has FreeType 2.13's `auto` contours/tags.
  Checked 2027-01-02 with `clang++ -std=c++11 -march=x86-64 -fsyntax-only` against FenrirOS headers (musl, libc++,
  the X11/ALSA/FreeType/JACK headers from the repository): juce_core fails before the seds and passes after;
  juce_events, juce_data_structures, juce_audio_basics, juce_audio_formats, juce_audio_devices, juce_audio_processors
  (failed on back_inserter before the <iterator> sed), juce_graphics, juce_gui_basics, juce_gui_extra,
  juce_audio_utils, the LV2, VST2 and standalone client files, ADLplug's own sources (ADLplug_core, the OPL3 and
  OPN2 parts, jack_main.cc without NSM: liblo's headers were not at hand) and libADLMIDI/libOPNMIDI pass after
  them (and the fmt sed). Not built, not linked.
- **CPU**: no -march or SIMD flags (libADLMIDI/libOPNMIDI drop -O3 to -O2 themselves).
- **No tests**: upstream has none; the chip libraries' unit tests are off in ADLplug's build.

## Default audio output (JACK program)

Upstream's JACK program registers its two outputs and connects them only when started with `-a`, and then to the
ports of the first device among all JACK input ports. Under PipeWire nothing would be heard until the user connects
it. Changed (two seds in the setup step): it connects at start without `-a` (`-a` is still accepted and the help text
still lists it), and only to physical playback ports (`JackPortIsPhysical|JackPortIsInput`), as the geonkick recipe
does. PipeWire's libjack lists the default sink's ports first, so ADLplug/OPNplug play to the desktop's default
output; under jackd that is system:playback_1/2. Under an NSM session manager (NSM_URL set) the program starts with
start(false) as before: the session restores its connections. Its MIDI input is not connected (upstream): the user
connects a keyboard in qpwgraph or Carla. Not tested on a running system.

The plugins' audio is routed by their host.

## Desktop entries (upstream's)

resources/application/ADLplug.desktop and OPNplug.desktop (Name, Comment with French translations, Icon,
Categories=AudioVideo;Audio;Music;Midi), installed by upstream with 32/96 px icons in hicolor and pixmaps. They have no
Keywords: the install step adds `Keywords=synthesizer;synth;FM;instrument;chiptune;MIDI;plugin;` (the brief's
"Search words for the software centre" block).

## AppStream add-on (files/org.fenriros.plugins.ADLplug.metainfo.xml)

Extends `ardour9` (LV2, Linux VST2), `carla` (both), `lmms` (Carla Rack/Patchbay) and `org.rncbc.qtractor` (LV2,
VST2), as tal-noisemaker (LV2 + VST2). Not `org.zrythm.Zrythm`, which loads neither here.

## Licences

README "License": the parts written for ADLplug are BSL-1.0 (LICENSE). Bundled:
- JUCE (jpcima's 5.4.1 fork): GPL-3.0 ("GNU General Public License v.3"; juce_core, juce_events, juce_audio_basics,
  juce_audio_devices: ISC). So the binaries are GPL-3.0 as distributed.
- libADLMIDI: LGPL-3.0/LGPL-2.1-or-later/GPL-3.0-or-later/GPL-2.0-or-later (DOSBox OPL), Opal public domain.
- libOPNMIDI: LGPL-2.1-or-later (chip interfaces, Nuked, GENS), GPL-2.0-or-later (MAME YM2612, Genesis Plus GX),
  GPL-3.0-or-later (other parts), MIT (file reader); fmgen (NP2) not built, see above.
- wopl, wopn: LGPL-3.0. fmt 5.2: BSD-2-Clause (its LICENSE.rst; the README says 3-Clause). simpleini: MIT. folly headers:
  Apache-2.0. nonlib (nsm.h): ISC. sources/*/measurer: GPL-3.0; their DOSBox/MAME chips: GPL-2.0-or-later;
  opl3_waves.cc: LGPL-2.1. VeSTige.h: GPL-2.0-or-later.
- The licence files are installed in /usr/share/licenses/adlplug/.

## Names

"Yamaha", "OPL3", "OPN2", "AdLib", "Sega" appear as upstream uses them (descriptive: the chips emulated).

## History (newest first)

- 1.0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
