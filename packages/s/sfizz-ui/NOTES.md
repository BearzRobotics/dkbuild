# sfizz-ui

The sfizz SFZ sampler as plugins (SFZTools' sfizz-ui repository): an LV2 plugin with its X11 UI
(`/usr/lib/lv2/sfizz.lv2`) and a VST3 plugin (`/usr/lib/vst3/sfizz.vst3`), both called "sfizz" in a host's plugin
list. The editor (VSTGUI) loads an .sfz file, shows the keyboard, key switches and the instrument's controls.

## Name

`sfizz-ui`, upstream's repository name and Arch's package name. The plugin is "sfizz" to users, but `sfizz` is the
library and command-line programs (packages/s/sfizz, upstream's main repository); a software centre finds this
package by its add-on entry ("sfizz", keywords sampler, sfz, instruments), and `apk search sfizz` lists both.

## Source

Release 1.2.3 (2024-01-15; GitHub sfztools/sfizz-ui), the latest stable; 2.0.0-rc1 (2026-12-30) and the nightlies
are pre-releases. The release asset (named `sfizz-1.2.3.tar.gz`, 36 MB) holds every submodule: the library in
`library/` (diff -r: identical to the sfizz 1.2.3 release), VSTGUI 4, the VST3 SDK 3.7.8 (base, pluginterfaces,
public.sdk), LV2 headers, Pure Data headers.

## Decisions

- **The library is built again, inside this build.** The plugins link the library's internal static targets
  (sfizz::internal, sfizz::import, sfizz::messaging, ...; plugins/CMakeLists.txt) through `add_subdirectory(library)`;
  there is no switch to link a system libsfizz. So the plugins contain their own copy of sfizz 1.2.3, the same source
  as the sfizz package, with the same seds (abseil's str_cat.h, atomic_queue's `template` keyword) and the same
  system libraries (abseil, pugixml, SIMDe). `SFIZZ_SHARED`, `SFIZZ_JACK` and `SFIZZ_RENDER` are off so that this
  package does not install libsfizz, its headers, sfizz_jack or sfizz_render, which are the sfizz package's; the
  install step checks that none of them is there. Both recipes must move to a new version together.
- **LV2 headers**: the system's (`SFIZZ_USE_SYSTEM_LV2`; lv2 1.18.10 installs the old `lv2.h` that the CMake looks for).
- **VST3 SDK and VSTGUI stay bundled**: FenrirOS has no package of them, and the VST3 SDK 3.7.8 here is the one
  sfizz's code was written against. Under it the VST3 plugin is GPL-3.0-only (the SDK's pluginterfaces are
  "Steinberg VST3 License or GPL-3.0"; upstream ships gpl-3.0.txt in the bundle). The SDK's
  threadchecker_linux.cpp calls std::terminate without <exception> (libc++ does not include it through <cstdio>): a
  sed adds the include.
- **Pure Data external** (`PLUGIN_PUREDATA`): off, upstream's default. FenrirOS has no Pure Data to load it; turn it
  on if puredata is packaged. **VST2**: needs Steinberg's withdrawn VST2 SDK; not built. **AU**: macOS only.
- **zenity** in rundeps: the editor's file dialogs (load an instrument, load a scala file, save) are VSTGUI's X11 file
  selector, which runs `zenity` or `kdialog` (by PATH, execvpe) and shows nothing when neither exists.
- x86-64 baseline: the library's SIMD notes in sfizz/NOTES.md apply (SSE2 everywhere, AVX files dispatched at run
  time). VSTGUI and the plugins add no -m flags.
- Checked on 2027-01-01, without a build: plugins/common/plugin/*.cpp, plugins/lv2/sfizz.cpp, sfizz_lv2_common.cpp,
  plugins/vst/SfizzVstProcessor.cpp, SfizzVstState.cpp, SfizzVstController.cpp and the VST3 SDK sources the
  plugin compiles on Linux pass `clang++ -std=c++17 -march=x86-64 -fsyntax-only` against abseil 20260526 (after the
  seds; threadchecker_linux.cpp fails before its sed). VSTGUI's X11 code and the editor could not be checked (no
  X11/xcb/cairo/pango headers on the host). Nothing linked, loaded or run.
- No test suite of its own (`!check`); the library's tests run in the sfizz recipe.

## Default audio

A plugin: the host (Ardour, Carla, LMMS through Carla) routes its audio and MIDI. Nothing to change.

## Instruments

The plugin ships no instruments. Two small CC0 instruments that are released downloads are packaged as
`sfz-cowsynth` and `sfz-ganjo` (installed under /usr/share/sfz/<name>/; cf. their NOTES.md). sfizz searches
`~/Documents/SFZ instruments` (or the folder chosen in the editor) and `$SFZ_PATH`; /usr/share/sfz is opened with
the editor's file dialog.

## Desktop entries, AppStream

No desktop entry (plugins only). AppStream add-on files/org.fenriros.plugins.sfizz.metainfo.xml extends `ardour9`
(Ardour loads LV2 and VST3 instruments), `carla` (Carla hosts LV2 and VST3) and `lmms` (the lmms package is built with
Carla: its Carla Rack and Carla Patchbay instruments host LV2 and VST3 plugins, cf. lmms/NOTES.md). Keywords:
sampler, sfz, instruments, instrument, samples, plugins, lv2, vst, midi, music.

## Licences

- sfizz-ui: BSD-2-Clause (LICENSE); the LV2 plugin's own code ISC (plugins/lv2/LICENSE.md.in, installed as
  lv2-plugin-LICENSE.md); Ardour's LV2 extension header: ISC.
- The library inside (cf. sfizz/NOTES.md): BSD-2-Clause, with dr_libs (Unlicense OR MIT-0), stb_vorbis
  (MIT OR Unlicense), libaiff (MIT), WavPack (BSD-3-Clause), ghc::filesystem (MIT), atomic_queue (MIT), tunings (MIT),
  jsl (BSL-1.0), threadpool (Zlib), spline, kissfft, cpuid (BSD-3-Clause), hiir (WTFPL), cephes (LicenseRef-Cephes).
- VST3 SDK 3.7.8: pluginterfaces GPL-3.0-only (or Steinberg's proprietary licence), base and public.sdk BSD-3-Clause;
  so the VST3 plugin as a whole is GPL-3.0-only. ring_buffer: BSL-1.0. sfzt_auwrapper (macOS only, not built).
- VSTGUI 4: BSD-3-Clause; its miniz (MIT) and rapidjson (MIT); stb_image (MIT OR Unlicense); color-spaces (MIT).
- Editor fonts (embedded resources): Roboto (Apache-2.0); the two "Sfizz Fluent System" icon fonts, made from
  Microsoft's Fluent UI System Icons (MIT); sfizz-misc-icons (CC0-1.0, scripts/misc-icons/LICENSE.md; the GitHub,
  Discord and Open Collective logos from Simple Icons).
- The licence files are installed in /usr/share/licenses/sfizz-ui.

## History (newest first)

- 1.2.3 r1 (2027-01-01, the user: Ardour plugins like Sfizz and Geonkick): written. Not built.
