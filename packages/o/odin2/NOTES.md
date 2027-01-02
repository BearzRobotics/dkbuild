# odin2

TheWaveWarden's Odin 2: a semi-modular polyphonic synthesizer (analog, wavetable, multi, vector, chiptune, FM, PM
and noise oscillators; ten filter types; modulation matrix; arpeggiator/step sequencer; effects). JUCE 6.1.6 (the LV2
porting project's fork), CMake. Built here: the standalone program (/usr/bin/Odin2), LV2 (/usr/lib/lv2/Odin2.lv2),
VST3 (/usr/lib/vst3/Odin2.vst3) and CLAP (/usr/lib/clap/Odin2.clap). No VST2 upstream (JUCE_FORMATS has none; it
would need Steinberg's withdrawn SDK anyway).

The package is `odin2`, not `odin`: packages/o/odin is the Odin programming language. No file clashes (`/usr/bin/odin`
vs `/usr/bin/Odin2`).

## Source

Release v2.4.2 (2026-12-15, the latest; GitHub TheWaveWarden/odin2, not a pre-release). The release's assets are
binaries only (.deb, Linux/Mac/Windows installers), no source archive, so the source is the tag's archive, whose
libs/ submodule folders are empty. Each submodule is a further source at the commit the v2.4.2 tag records (read
with `gh api repos/TheWaveWarden/odin2/contents/libs?ref=v2.4.2`; tag commit 4723479), moved into place in setup:

| libs/ folder | repository | commit (date) |
|---|---|---|
| JUCELV2 | lv2-porting-project/JUCE (JUCE 6.1.6 with LV2) | e825ad97 (2023-03-04) |
| clap-juce-extensions | free-audio/clap-juce-extensions | f11e8c32 (2022-06-07) |
| clap-juce-extensions/clap-libs/clap | free-audio/clap (its own submodule) | 84ad6fe9 |
| clap-juce-extensions/clap-libs/clap-helpers | free-audio/clap-helpers (its own submodule) | 2bb43c18 |
| json | nlohmann/json | 960b763e (2024-07-07) |
| tuning-library | surge-synthesizer/tuning-library | 8eb7232a (2020-07-24) |

libs/JUCE (juce-framework/JUCE 2f980209) is also a submodule but CMakeLists.txt uses it only on macOS and Windows
(`if(UNIX AND NOT APPLE) add_subdirectory(libs/JUCELV2)`), so it is not fetched. These are the commits upstream's own
release build uses, not separate releases of those libraries: the submodules are part of Odin's release. Nothing is
downloaded at build time (no FetchContent/CPM in Odin, JUCE 6.1's CMake or clap-juce-extensions; juceaide is built
from the JUCE tree at configure time).

## Build

- `%cmake` (Release) with `-DODIN2_COPY_PLUGIN_AFTER_BUILD=OFF` (upstream's default ON copies the built plugins into
  the builder's ~/.vst3, ~/.lv2, ~/.clap) and `-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON` (CMakeLists.txt writes
  `git rev-parse` into GitCommitId.h; nothing in Source/ reads GIT_COMMIT_ID, and without git it is "deadbeef" in
  every build).
- CPU flags: none upstream (no -march/-msse/-mavx in Odin, JUCE's CMake or clap-juce-extensions), so our flags decide.
- LTO: JUCE's `juce_recommended_lto_flags` (linked by Odin) adds -flto for Release. Left as upstream has it; if the
  link crashes as other recipes' LTO links did (podofo, rspamd, bibletime), that target in CMakeLists.txt is the
  place (or `!lto`).
- LV2: JUCE's fork builds its own `lv2_ttl_generator` and runs it after the link on Odin2.so (dlopen; it instantiates
  the plugin) to write manifest.ttl and the other .ttl files; the install step checks manifest.ttl. Odin's constructor
  reads/creates ~/.local/share/odin2/odin2.conf, so this step needs a writable $HOME in the sandbox. Needs the
  system LV2 headers (lv2-devel: `lv2/lv2plug.in/ns/...` paths, which lv2 1.18 still provides).
- JACK: JUCE 6's JUCE_JACK is 0 by default and Odin does not set it: the standalone uses ALSA only (below). Not
  turned on (upstream's choice; ALSA "default" is PipeWire here).
- Tests: none upstream.

## Source edits (seds in setup, each with a grep/test; JUCE's files have CRLF line ends and the seds keep the \r)

Checked on 2027-01-01 with the host's clang 23.1.8 (musl, libc++, `-std=c++17 -fsyntax-only`), with the headers
of the tree's alsa-lib, freetype 2.15, libX11 and extensions, libglvnd, lv2 -devel packages unpacked from repo/ into a
scratch directory and hand-written JucePlugin_* defines: before the seds, juce_core stopped at `<execinfo.h>`, every
module using juce_audio_basics at `std::alignment_of`, juce_audio_processors at AudioPluginInstance, the VST3
wrapper at libc++'s `<stdatomic.h>` error and the CLAP wrapper at `std::terminate`; after them, all 15 JUCE modules,
the VST3, LV2 and Standalone wrappers and clap-juce-extensions compile with no error. Odin's own Source/ files: see
the last entry of this section. Not checked: the CMake configure (juceaide), linking, and the build itself.

- `<execinfo.h>` (glibc's backtrace()): included, and used by getStackBacktrace(), only where the header exists
  (`__has_include`); on musl getStackBacktrace() returns nothing, as JUCE does on Android/WASM. Only crash reports use it.
- `_NL_IDENTIFICATION_LANGUAGE`/`_TERRITORY` (glibc nl_langinfo items) do not exist in musl: without glibc
  (`__GLIBC__` undefined) getUserLanguage()/getUserRegion() take JUCE's own BSD path (language from LANG, no region).
- AudioPluginInstance's unused template constructor calls an AudioProcessor constructor that does not exist; clang
  19+ rejects it even uninstantiated: deleted (JUCE 7 removed it too).
- `<type_traits>` added to juce_StandardHeader.h's standard includes (libc++ does not bring it in through the others;
  JUCE 7 lists it there).
- VST3 SDK 3.7.2 funknown.cpp: on Linux with libc++ it includes C's `<stdatomic.h>`, which libc++ refuses beside
  `<atomic>` before C++23; the include is dropped and its one use, atomicAdd(), becomes `__atomic_add_fetch(&var, d,
  __ATOMIC_SEQ_CST)` (the same atomic add returning the new value).
- clap-helpers (plugin.hxx, host-proxy.hxx) call `std::terminate` without `<exception>`: included.
- `struct stat64`/`stat64()`: musl declares them only with `_LARGEFILE64_SOURCE`, added to CFLAGS/CXXFLAGS.
- Odin's Source/*.cpp (the 100 files CMakeLists.txt compiles), with a hand-written JuceHeader.h and an empty
  BinaryData.h in place of the generated ones: no errors other than the undeclared `BinaryData` namespace (the
  stub), so no further source edits. The files that use BinaryData heavily (the GUI asset tables) stopped at
  clang's 20-error limit, so their later lines were not checked.

## Default audio

The standalone is JUCE 6.1's StandaloneFilterWindow. JUCE 6.1 lists device types in the order ALSA, JACK
(juce_AudioDeviceManager.cpp), and JACK is not compiled in (JUCE_JACK 0), so the type is ALSA; its device list puts
"default" first (juce_linux_ALSA.cpp: "make sure the default device is listed first"), so with no saved settings
Odin plays to ALSA's "default", which is PipeWire once pipewire's ALSA configuration is linked into /etc/alsa/conf.d
(pipewire r4): the system default. Nothing to change. MIDI inputs are not opened automatically on Linux (JUCE opens
them by itself only on iOS/Android): the user picks them in Options → Audio/MIDI Settings, as for the other JUCE
standalone synths. Not checked at run time.

## Desktop entry (files/odin2.desktop, written here: upstream ships none)

Name=Odin 2; GenericName=Synthesizer; Comment=Semi-modular synthesizer; Exec=Odin2; Icon=odin2;
Categories=AudioVideo;Audio;Music;Midi;; Keywords=synthesizer;synth;music;MIDI;plugin;. The icon is upstream's logo
(manual/graphics/logo.png, 600x515, the only logo in the tree), installed as /usr/share/pixmaps/odin2.png: it is not
square, so it does not belong in a hicolor size folder.

## AppStream add-on (files/org.fenriros.plugins.Odin2.metainfo.xml)

Extends `ardour9` (LV2, VST3) and `carla` (LV2, VST3, CLAP). Not Audacity: an instrument. Not LMMS (its stable 1.2.2
loads no LV2/VST3/CLAP).

## Presets

The factory presets (assets/Soundbanks/Factory Presets, 261 files with the User Patches folder) are compiled into
the program and plugins (assets/CMakeLists.txt, juce_add_binary_data) and shown as "Static Factory Presets"; nothing
is installed for them. User soundbanks live in ~/.local/share/odin2/Soundbanks, which Odin creates itself. The
presets have no licence of their own: they are part of the repository, whose LICENSE puts everything but the font
under the GPL ("The Odin 2 source code is distributed under the GNU GPLv3 license ... with the exception of the
font"); many carry contributors' tags in their names ([RM], [psylion], ...). Recorded as the program's licence.

## Licences

- Odin 2: GPL-3.0-or-later (LICENSE; file headers "version 3 of the License, or (at your option) any later version").
  The Aldrich font (assets/font/Aldrich-Regular.ttf, compiled in): OFL-1.1 (assets/font/OFL.txt, installed).
- JUCE 6.1.6 (LV2 fork): juce_audio_basics, juce_audio_devices, juce_core, juce_events: ISC; the other modules:
  GPL-3.0 (JUCE's open-source option, "GPL v.3"; recorded as GPL-3.0-only). Bundled in JUCE and compiled in: FLAC,
  Ogg Vorbis (BSD-3-Clause), libpng (Libpng), libjpeg (IJG), zlib (Zlib). The VST3 SDK 3.7.2: Steinberg's VST3
  licence or GPL-3.0 (taken under GPL-3.0). The LV2 headers come from the system's lv2 (ISC).
- clap, clap-helpers, clap-juce-extensions, nlohmann/json, tuning-library: MIT.
- Licence files installed in /usr/share/licenses/odin2.

## History (newest first)

- 2.4.2 r1 (2027-01-01, the user: Ardour plugins): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
