# lmms

LMMS (GPL-2.0-or-later): pattern/beat editor, piano roll, song editor, built-in synthesizers (TripleOscillator,
ZynAddSubFX, Monstro, LB302, SID, NES, Mallets (STK), Kicker...), SoundFont and GIG players, LADSPA effects (the
bundled CAPS, CMT, TAP, SWH and Calf suites) and a mixer.

## Version: 1.2.2 (2020), the latest stable release

Upstream's newer line, 1.3.0, exists only as pre-releases: 1.3.0-alpha.1 (2020) and 1.3.0-alpha.2 (2026-09-06; Qt 6,
LV2, Linux VST, SDL2). Releases only (AGENTS.md rule 6), so 1.2.2, the Qt 5 version Arch, Debian and Void still
ship. If the maintainer opts in 1.3.0-alpha.2, the recipe changes substantially (Qt 6, lilv/suil, the 1.3 submodule
set, Carla) — a new recipe rather than an update.

## Source

The release tarball `lmms_1.2.2.tar.xz` carries the git submodules the 1.2.2 build uses (ZynAddSubFX, rpmalloc, the
LADSPA suites, Carla's headers, qt5-x11embed); the recipe checks two of them. Nothing else is downloaded.

## Patches (patches/)

- `cmake-4.patch`: Arch's (packaging/packages/lmms, 2025-07). CMake 4 refuses `cmake_minimum_required` below 3.5 and
  the OLD behaviour of CMP0026 (reading a target's LOCATION): the top CMakeLists.txt asks for 3.5, drops the old
  policy settings, and the bin2res helper is run by target name instead of through its LOCATION. It also updates
  qt5-x11embed's and vst_base's CMake files, which are not built here (VST off). Checked in setup: the 3.5 line and
  no CMP0026.
- `kf5widgetsaddons.patch`: upstream's fix (in Arch and Void as well): 1.2.2 opens KF5WidgetsAddons with QLibrary and
  calls a private symbol at start-up, which crashes with KWidgetsAddons 5.101 and later when KDE Frameworks 5 are
  installed. The fix removes that and deletes KXmlGui's accelerator initializer instead. Checked in setup: no
  `disableAutoKeyAccelerators` left.

## Options

Off, with reasons:

- VST (`WANT_VST`): 1.2.2's VST host is a 32-bit Winelib program (RemoteVstPlugin) that links `libwine`, removed in
  Wine 6.0 (2021); it cannot be built against a current Wine. 1.2 has no Linux-native VST support (that is 1.3).
  Also why qt5-qtx11extras and qt5-x11embed are not needed: only the VST code uses them.
- Carla (`WANT_CARLA=ON`, with the system's carla 2.5.10): the "Carla Rack" and "Carla Patchbay" instruments host LV2,
  VST2, VST3 and LADSPA plugins (LMMS 1.2 loads none of those itself), so the LSP, x42, ZAM, Calf, Dragonfly and Surge
  XT plugins work in LMMS through them. patches/carla-export.patch (Arch's lmms-carla-export.patch): Carla 2.4
  renamed the export macro the two declarations in plugins/carlabase/carla.h use. The setup checks that the real
  carlarack plugin is built, not the dummy library LMMS makes when Carla is missing.

Everything else is on and checked after configure: SDL (1.2 API, sdl12-compat), ALSA, PulseAudio, JACK (weakly
linked, PipeWire's libjack), PortAudio, libsoundio, sndio; FluidSynth, libgig, STK, FLTK (ZynAddSubFX's editor), LAME,
Ogg Vorbis. New dependencies written for this recipe: fltk, libgig, libsoundio, stk.

## Default audio

Nothing to change. With no configuration LMMS tries its output backends in the order SDL, ALSA, PulseAudio, OSS,
sndio, JACK (src/core/Mixer.cpp, tryAudioDevices) and SDL opens the default output (sdl12-compat, SDL 2/3, PipeWire or
PulseAudio). ALSA, if chosen, uses the device `default` (PipeWire, through /etc/alsa/conf.d) unless AUDIODEV says
otherwise. LMMS 1.2 records no audio, so there is no input device to choose; MIDI input is the ALSA sequencer.

## Software centre

Desktop entry `lmms.desktop` (catalog id lmms): Name=LMMS, GenericName=Music production suite, Comment=Music sequencer
and synthesizer, no Keywords line. The install adds Keywords=music;DAW;beat;drums;synthesizer;sequencer;MIDI;production;.

## Licences

GPL-2.0-or-later (LMMS, ZynAddSubFX, CAPS, CMT, TAP, SWH, reSID), LGPL-2.1-or-later (the bundled Calf LADSPA code,
the OPL2 emulator, Game_Music_Emu's Gb_Apu), MIT (portsmf, MIDI import), rpmalloc (public domain, or MIT where that is
not recognised; SPDX `Unlicense OR MIT` is how it is usually written).

## History (newest first)

- 1.2.2 r1 (2027-01-01, the user: music apps): written. Not built. Expect libc++ missing-include fixes on first build
  (1.2.2 predates clang 20 / libc++ 20; Arch and Void build it with GCC).
