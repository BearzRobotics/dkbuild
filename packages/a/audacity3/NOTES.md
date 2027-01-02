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
| /usr/lib/audacity/modules | /usr/lib/audacity3/modules | follows `_PKGLIB`; found at run time through `LowerCaseAppNameInPath` (sed) |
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

## Source changes

All in `setup`, each followed by a check: `AUDACITY_NAME`, `_PKGLIB`, `_PKGDATA` (CMakeLists.txt), the path
lowering in lib-files/FileNames.cpp, and LoadLV2.cpp's `SUIL_MODULE_DIR`: upstream sets it to `PKGLIBDIR`, which its
CMake copies from an undefined `_PKGLIBDIR`, so the variable is set to "" and suil (src/suil_internal.h) looks for
"/libsuil_x11_in_gtk3.so": LV2 plugins with X11 interfaces open no window. The line is removed; the system suil
uses its own module directory. VST3 SDK: `stdc++fs` removed from its link line (libc++ has std::filesystem built in).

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

- 3.7.9 r1 (2027-01-01, the user: ship Audacity 3 beside 4): written. Not built.
