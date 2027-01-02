# giada

Giada (Monocasual Laboratories): a loop machine, drum machine and live sampler for live performance and DJing, with
sample and MIDI channels, scenes, actions, MIDI learn, time-stretching (Rubber Band) and plugin hosting (LV2 and VST3,
through JUCE). FLTK interface, RtAudio (ALSA, JACK, PulseAudio) and RtMidi. CMake.

## Source

Release 1.6.1 (2026-12-21, the latest; GitHub monocasual/giada). The release asset giada-1.6.1-src.tar.gz (21 MB) is
the tag with its submodules: JUCE 8.0.12, RtAudio (monocasual's fork, 6.0), FLTK release-1.4.5, the VST3 SDK,
concurrentqueue, geompp, mcl-utils, mcl-audio-buffer, realtime-model. Nothing is downloaded at build time (the one
FetchContent call pointed at the bundled FLTK; it is replaced, below). vcpkg.json lists the other libraries, which
come from the system: rtmidi 6.1.0, rubberband 4.0.0, libsndfile, libsamplerate, fmt 12, nlohmann-json 3.12.

The bundled src/deps/vst3sdk is not used: JUCE's VST3 host builds with JUCE's own copy of the SDK.

## Decisions

- **System FLTK.** Upstream builds src/deps/fltk (tag release-1.4.5, commit a9b11135) with FetchContent; the tree's
  fltk is the same release. The recipe replaces the FetchContent block with `find_package(FLTK 1.4 CONFIG REQUIRED)`,
  links the shared libraries (fltk::fltk-shared, fltk::images-shared) and drops `add_dependencies(giada fltk)` (three
  seds with greps). The bundled RtAudio stays: it is monocasual's fork and is compiled into the program as a source
  file, not a library.
- **X11, not Wayland (fl_disable_wayland).** The tree's FLTK is hybrid (Wayland and X11) and picks Wayland in a
  Wayland session; so would upstream's bundled build, whose FLTK_BACKEND_WAYLAND defaults to ON. Giada opens a
  plugin's editor by handing JUCE the FLTK window's X11 id (pluginWindowGUI.cpp: `addToDesktop(0, fl_xid(this))`),
  which a Wayland window does not have. FLTK's documented switch (README.Wayland.txt): the program defines
  `FL_EXPORT bool fl_disable_wayland = true;` and exports it (CMAKE_ENABLE_EXPORTS=ON, i.e. -rdynamic), and FLTK then
  uses X11 (XWayland) always. Added to src/main.cpp by sed. Not tried on a desktop: if upstream turns out to handle
  Wayland editors, this can go.
- **libstdc++fs**: upstream links `stdc++fs` on Linux (libstdc++'s old <filesystem> library). libc++ has none; the
  sed drops it.
- **VST3 on** (WITH_VST3, off by upstream's default): JUCE's VST3 host. LV2 hosting is always on (JUCE_PLUGINHOST_LV2).
  **VST2 off**: it needs Steinberg's withdrawn VST2 SDK.
- **ALSA, PulseAudio, JACK**: all on (upstream's defaults). libpulse (PipeWire's pulse server) and PipeWire's
  libjack.so.0 (pipewire-devel's jack.pc at build time) are linked directly, so the library scan finds them.
- **CPU flags**: none in Giada's CMake; JUCE's juce_recommended_config_flags sets optimisation only.
- **Icon**: the desktop entry says Icon=giada, but the install rule installs the icon as
  com.giadamusic.Giada.svg; the install step points the entry at the installed name.
- **Tests**: `-DWITH_TESTS` adds Catch2 and a `--run-tests` switch, but the release's CMakeLists.txt adds none of
  tests/*.cpp to the target, so there is no suite to run: `!check`.
- Checked here: the FLTK, stdc++fs and main.cpp seds on the release's files (dash, greps pass);
  `clang++ -std=c++23 -fsyntax-only -march=x86-64` of mcl-utils and the realtime-model/mcl-audio-buffer headers. The
  host has no ALSA, JACK, PulseAudio or FLTK headers, so the rest was not compiled. Not built.

## Default audio input and output

First start (no ~/.config/Giada/giada.conf): sound system UNSPECIFIED and output/input device -1 ("auto",
const.h). RtAudio then takes the first compiled API that has devices, in the order ALSA, JACK, PulseAudio
(RtAudio.cpp rtaudio_compiled_apis). Its ALSA device list puts "default" first ("Default ALSA Device", when
`snd_ctl_open("default")` works) and marks it the default device, and Giada opens getDefaultOutputDevice() /
getDefaultInputDevice() for -1. PipeWire's ALSA configuration (linked into /etc/alsa/conf.d by pipewire r4) defines
both pcm.!default and ctl.!default as PipeWire, so Giada plays to and records from the desktop's default devices. No
hw:0. With JACK chosen in the settings, Giada opens its ports with RTAUDIO_JACK_DONT_CONNECT and never names
system:* ports; PipeWire's JACK connects new clients to the default devices. Nothing changed in the package.
(Without PipeWire's ALSA configuration there would be no ctl "default", and RtAudio would fall back to the first
card's hw device.)

## Catalog id (AppStream)

`com.giadamusic.Giada` (the desktop file com.giadamusic.Giada.desktop; upstream's metainfo has the same id). Giada
hosts LV2 and VST3 plugins, so plugin add-ons that ship LV2 or VST3 effects and instruments could add
`<extends>com.giadamusic.Giada</extends>`. Not LADSPA, DSSI, CLAP or VST2. No recipe was changed.

## Desktop entry (extras/com.giadamusic.Giada.desktop)

Name=Giada; Comment=Drum machine and loop sequencer; Categories=Music;AudioVideo;Audio;Midi;...;
Keywords=midi;jackd;alsa;pulse;audio;sound;loop; upstream; the recipe adds looper;sampler;drum machine;beats;live;dj;
music;plugins;.

## Licences

- Giada: GPL-3.0-or-later (COPYING is GPL-3; file headers "version 3 ... or any later version"). Upstream's metainfo
  says `GPL-2.0+`, which disagrees with the source; the recipe follows the source.
- geompp, mcl-utils, mcl-audio-buffer (Monocasual): GPL-3.0.
- realtime-model (Monocasual, header-only, compiled in): **no licence file or header at all**, in the release or in
  its own repository. Same author as Giada and shipped inside Giada's release, so it is taken to be under Giada's
  licence; asking upstream to add one would settle it (not done: no upstream contact).
- JUCE 8.0.12: AGPL-3.0 (its open-source option), so the program as distributed is under AGPL-3.0 as well; JUCE's
  bundled VST3 SDK (MIT), LV2 host libraries (lilv/serd/sord/sratom: ISC), zlib (Zlib), pnglib (Libpng),
  sheenbidi (Apache-2.0).
- RtAudio: MIT-style (RtAudio licence). concurrentqueue: BSD-2-Clause or BSL-1.0 (its choice).
- FLTK (system library): LGPL-2.0 with the FLTK exception.

## History (newest first)

- 1.6.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
