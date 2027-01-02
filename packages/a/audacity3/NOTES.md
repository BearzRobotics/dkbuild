# audacity3

Audacity 3.7.9, the last 3.x release (tag Audacity-3.7.9; upstream keeps the 3.7 series for maintenance), shipped
beside Audacity 4 (the `audacity` package, 4.0.2). Audacity 4.0 has no Vamp or LADSPA hosting, no note (MIDI) tracks,
no mixer board, no macros or scripting (mod-script-pipe), no play-at-speed and no modules, so Intel's OpenVINO AI
module can only ever load into 3.7. wxWidgets (GTK 3) GUI.

## Build

- Conan off (`audacity_conan_enabled=Off`), libraries from the system (`audacity_lib_preference=system`) and
  `audacity_obey_system_dependencies=On`: a system library that is missing stops the configure instead of silently
  building the bundled copy from lib-src. Bundled on purpose: sbsms and portsmf (not packaged; static, built from
  lib-src), pffft (always bundled), portmixer and libnyquist (only exist inside Audacity).
- No networking, update check, audio.com upload, URL schemes or crash reports (all `Off`).
- Plugin hosting: LV2 (system lilv/suil), LADSPA, VST2 (Audacity's own headers), VST3 (the VST3 SDK, built during
  configure by upstream's Findvst3sdk.cmake from `VST3_SDK_DIR`) and Vamp (system vamp-hostsdk). The SDK is
  v3.7.12_build_20, the version the audacity (4) recipe builds with; conan would use 3.7.7. Its licence is GPL-3.0 or
  Steinberg's; Audacity's `audacity_bundle_gplv3` default (On) declares the whole GPL-3.0, as upstream's binaries.
- Modules: every module upstream builds on Linux, mod-script-pipe among them (`audacity_module` installs them to
  /usr/lib/audacity3/modules). Audacity lists a new module as "New" in Preferences > Modules and loads it only once
  the user enables it; that default is kept.
- FFmpeg is not linked: mod-ffmpeg opens `libavformat.so.N` with dlopen, N from 63 down to 55
  (lib-ffmpeg-support/impl has headers for FFmpeg 2.3 to 9.0; `FFmpegAPIResolver` registers each). The tree's FFmpeg
  9.1 is libavformat.so.63 / libavcodec.so.63 / libavutil.so.61, the newest it knows. `rundeps` names ffmpeg-libs,
  since the library scan cannot see a dlopen.
- libc++: the common standard headers are force-included in every C++ file, as in the audacity recipe (its au3 part
  is this code and needed them one after another).
- The manual (audacity-manual 3.7.9 release, CC-BY-3.0, 26 MB) goes to /usr/share/audacity3/help/manual in the
  `audacity3-manual` subpackage, so Help > Manual works offline.

## Beside Audacity 4: the renamed paths

Audacity 4.0.2 r9 installs (from its apk): /usr/bin/audacity, /usr/share/applications/org.audacityteam.Audacity.desktop,
/usr/share/metainfo/org.audacityteam.Audacity.appdata.xml (id org.audacityteam.Audacity),
/usr/share/icons/hicolor/{16..512}/apps/audacity.png and mimetypes/application-x-audacity.{png,svg},
/usr/share/mime/packages/audacity.xml, /usr/share/audacity/{nyquist-plug-ins,nyquist-runtime}, /usr/share/audacity-4.0,
/usr/lib/libsbsms.so.10 (audacity-libs) and /usr/share/licenses/audacity.

Audacity 3 upstream installs /usr/bin/audacity, /usr/lib/audacity (libraries, modules/), /usr/share/audacity
(nyquist, plug-ins, help), audacity.desktop, metainfo/audacity.appdata.xml with the same id
org.audacityteam.Audacity, hicolor icons named audacity, pixmaps, mime/packages/audacity.xml, man1/audacity.1,
doc/audacity and locale/*/LC_MESSAGES/audacity.mo. Here:

| upstream | audacity3 | how |
|---|---|---|
| /usr/bin/audacity | /usr/bin/audacity3 | `AUDACITY_NAME` (sed in CMakeLists.txt; upstream's own switch) |
| /usr/lib/audacity (libraries, RPATH) | /usr/lib/audacity3 | sed `_PKGLIB` |
| /usr/lib/audacity/modules | /usr/lib/audacity3/modules | follows `_PKGLIB`; found at run time beside Audacity's libraries (below) |
| /usr/share/audacity (nyquist, plug-ins) | /usr/share/audacity3 | sed `_PKGDATA`; found through `AUDACITY_NAME` |
| /usr/share/doc/audacity | /usr/share/doc/audacity3 | `AUDACITY_NAME` |
| audacity.desktop | org.audacityteam.Audacity3.desktop (Name=Audacity 3, Exec …audacity3 %F, Icon=audacity3) | mv + sed; Exec/Icon from `AUDACITY_NAME` |
| metainfo/audacity.appdata.xml, id org.audacityteam.Audacity | metainfo/org.audacityteam.Audacity3.metainfo.xml, id org.audacityteam.Audacity3, name "Audacity 3" | mv + sed |
| icons/hicolor/scalable/apps/audacity.svg | …/audacity3.svg | mv |
| icons/hicolor/{16,22,24,32,48}/audacity.png (upstream misses apps/) | icons/hicolor/{size}/apps/audacity3.png | mv |
| pixmaps/audacity.xpm, audacity16.xpm, audacity32.xpm | audacity3.xpm, audacity3-16.xpm, audacity3-32.xpm | mv |
| mime/packages/audacity.xml | mime/packages/audacity3.xml | mv (same content as Audacity 4's: either package alone defines the types) |
| man1/audacity.1 | man1/audacity3.1 | mv + sed |
| — | /usr/share/audacity3/help/manual | the manual |

Not renamed: /usr/share/locale/*/LC_MESSAGES/audacity.mo (the catalogue name is a string in lib-strings; Audacity 4
uses Qt .qm files in /usr/share/audacity-4.0, so nothing clashes) and pixmaps/gnome-mime-application-x-audacity-project.xpm
(a MIME icon, named after the type).

MIME associations: Audacity 3 keeps upstream's MimeType list (.aup3/.aup projects, WAV, AIFF, FLAC, MP3, Ogg, and
the FFmpeg types). Audacity 4's desktop file names only `application/x-audacity`, which no MIME package defines, so
without Audacity 3's line nothing would open an .aup3 project by double-click.

## Settings in ~

With `AUDACITY_NAME=audacity3` the XDG directories are ~/.config/audacity3 (audacity.cfg, pluginregistry.cfg,
pluginsettings.cfg), ~/.local/share/audacity3 (macros, Plug-Ins, the single-instance IPC key), ~/.cache/audacity3 and
~/.local/state/audacity3. Stock Audacity 3 and Audacity 4's au3 part (built without AUDACITY_NAME) use .../audacity;
Audacity 4's own settings are Qt's (organisation "Audacity", application "Audacity4"). So the two never share a
plugin registry or preferences. Exception (upstream behaviour in both): if ~/.audacity-data exists (Audacity 2.x
users), both use it. Settings from another distribution's Audacity 3 in ~/.config/audacity are not picked up
(copy them to ~/.config/audacity3). Temporary project files: Audacity 3's default is /var/tmp/audacity-$USER,
Audacity 4 keeps its own under its Qt data directory (SessionData).

## Where the modules are found

`ModuleManager::FindModules` looks in `<dir>/modules` for every directory of `FileNames::AudacityPathList()`. The
one that holds them is the directory of Audacity's own libraries (`GetLibraryPath()`, dladdr of lib-files:
/usr/lib/audacity3), so /usr/lib/audacity3/modules. `FileNames::ModulesDir()` is in that list too, but it is not
that directory: it is `BaseDir()/modules`, and on Linux `BaseDir()` is the parent of wxStandardPaths' plugins
directory (`wxFileName("/usr/lib/audacity3").GetPath()`), so /usr/lib/modules, which does not exist and is not
used. The same `BaseDir()` is why Intel's module reads its models from /usr/lib/openvino-models (below).

## Intel's OpenVINO AI module (audacity3-openvino)

[openvino-plugins-ai-audacity](https://github.com/intel/openvino-plugins-ai-audacity) v3.7.1-R4.2 (2024-12-20,
the latest release; GPL-3.0-only): `mod-openvino`, an Audacity module with AI effects that run on the CPU (or an
Intel GPU) through OpenVINO: Music Separation (Demucs v4), Noise Suppression (DeepFilterNet 2/3,
noise-suppression-denseunet-ll-0001), Whisper Transcription (whisper.cpp with the OpenVINO encoder; labels),
Super Resolution (AudioSR) and Music Generation (MusicGen). Built here, in Audacity's tree, as upstream's Linux
build does (copy `mod-openvino` to modules/, `add_subdirectory(mod-openvino)` after the module folders), and split
into the subpackage `audacity3-openvino`: the rest of Audacity 3 does not depend on it.

- Against 3.7.9: the release is written for 3.7.1. Every Audacity header it includes is the same in 3.7.9 or has
  only additions (ShuttleGui.h: AddGradientButton; BasicUI.h: ProcessIdle; LabelTrack.h: podcast chapters, a
  defaulted parameter of Export); modules/CMakeLists.txt is unchanged. Upstream's development branch (`next`,
  R5, model manager, OpenVINO GenAI, MusicGen removed) has no release: not used.
- Dependencies: openvino (C++ runtime; the CPU plugin is loaded with dlopen, so the subpackage depends on
  `openvino`), libtorch from the pytorch package (`find_package(Torch)` from site-packages/torch/share/cmake; the
  module gets an rpath to site-packages/torch/lib), whisper.cpp 1.9.6 with its OpenVINO encoder, built in this recipe
  (below), OpenCL (ocl-icd, opencl-clhpp).
- whisper.cpp: a second source, the same release as packages/w/whisper.cpp, built in `setup` (Audacity's configure,
  which follows, looks for it) with `WHISPER_OPENVINO=ON`, static and position-independent, CPU backend only at the
  baseline x86-64 level, no OpenMP, into /build/whisper-openvino; only mod-openvino links it (libwhisper.a, then
  libggml, libggml-cpu, libggml-base, appended to its link). Nothing of it is installed but its licence. Why not the
  whisper.cpp package: ffmpeg links that one, and with OpenVINO in it every ffmpeg-libs install would pull in
  openvino and whisper.cpp would wait for the openvino build (the maintainer's decision, 2027-01-01). Upstream pins
  whisper.cpp 1.5.4; 1.9.6 has every call and field the module uses except `whisper_full_params.speed_up` (removed
  in 1.6.0; the module always sets it to false), whose assignment a sed removes. The decoder runs in ggml at the
  baseline level (SSE2): slower than the package's per-CPU backends, but the encoder, the heavy part, runs in
  OpenVINO, which dispatches by CPU itself.
  openvino-tokenizers is not needed: only MusicGen loads it (`libopenvino_tokenizers.so`, at run time), and the
  MusicGen models are not packaged.
- Models: `BaseDir()/openvino-models`, and on Linux `FileNames::BaseDir()` is the directory above
  wxStandardPaths' plugins directory (`/usr/lib/audacity3` → `/usr/lib`; upstream's guide copies them to
  /usr/local/lib/openvino-models for its /usr/local build). So the model packages install /usr/lib/openvino-models:
  audacity3-openvino-models-demucs, -deepfilternet, -noise-suppression, -whisper-base, -whisper-small,
  -whisper-small-tdrz, -super-resolution. An effect lists only the models it finds. Compiled-model caches go to
  ~/.local/share/audacity3/openvino-model-cache.
- MusicGen: its models (Intel/musicgen-static-openvino) are CC-BY-NC-4.0, not free: not packaged. The effect
  stays in the module and finds no model.
- Default off: a new module is "New" in Preferences > Modules and is loaded only once the user enables it and
  restarts Audacity (upstream behaviour, kept).
- The python version is part of the rpath (/usr/lib/python3.X/site-packages/torch/lib): a new python3 minor
  version needs pytorch and audacity3 rebuilt together.

## Source changes

All in `setup`, each followed by a check: `AUDACITY_NAME`, `_PKGLIB`, `_PKGDATA` (CMakeLists.txt), the path
lowering in lib-files/FileNames.cpp, and LoadLV2.cpp's `SUIL_MODULE_DIR`: upstream sets it to `PKGLIBDIR`, which its
CMake copies from an undefined `_PKGLIBDIR`, so the variable is set to "" and suil (src/suil_internal.h) looks for
"/libsuil_x11_in_gtk3.so": LV2 plugins with X11 interfaces open no window. The line is removed; the system suil
uses its own module directory. VST3 SDK: `stdc++fs` removed from its link line (libc++ has std::filesystem built in). mod-openvino: added to modules/CMakeLists.txt, the static
whisper.cpp's ggml archives and an rpath to libtorch appended to its CMakeLists.txt, the `speed_up` assignment removed
(above).

## Default audio

No preference on first start: Audacity's device toolbar takes the first host API with devices, PortAudio's ALSA
(PortAudio registers ALSA first on Linux), and with no device preference uses that host's default device
(`Pa_GetHostApiInfo()->defaultOutputDevice`/`defaultInputDevice`), which PortAudio's ALSA sets to the PCM "default"
when it exists: FenrirOS' "default" is PipeWire. Playback and recording go to PipeWire without setup. (Read from
AudioIOBase.cpp, AudioSetupToolBar.cpp and DeviceManager.cpp; not run.) The desktop file keeps upstream's
`env GDK_BACKEND=x11`: Audacity 3 runs on XWayland under a Wayland desktop.

## Open points

- wxWidgets: the tree's recipe is 3.4.0 (not built yet; the repository has 3.2.8). Audacity 3.7 is written for wx
  3.1/3.2; 3.3/3.4 change defaults (wxUSE_STD_CONTAINERS=1, WXWIN_COMPATIBILITY_3_0=0, no global operators) and
  upstream issue #8934 reports 3.7.4 failing with wx 3.3.0 (the wxTimerEvent part of it is gone in 3.7.9). Whether
  3.7.9 builds with wx 3.4 shows only in the build.
- The "What's New" dialog at start (`audacity_has_whats_new`, upstream default On) is kept: links only, nothing is
  fetched.

## History (newest first)

- 3.7.9 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): Intel's OpenVINO module added as the
  subpackage audacity3-openvino (not built yet, so no release bump). Not built.
- 3.7.9 r1 (2027-01-01, the user: ship Audacity 3 beside 4): written. Not built.
