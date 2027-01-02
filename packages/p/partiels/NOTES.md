# partiels

Partiels (IRCAM, Pierre Guillot): a program to analyse sound files with Vamp plugins, show the results (spectrograms,
pitch curves, markers, tables) in groups and tracks, edit them, and export them (images, CSV, JSON, CUE, SDIF,
Reaper). Its own Vamp plugins (spectrogram, spectrum, centroid, amplitude follower, onsets: partiels-vamp-plugins)
are built in; any Vamp plugin on the system is found too. Version 3 adds "Neuralyzer", an assistant that runs a local
language model with llama.cpp (the model is a file the user provides or downloads) or talks to a remote one. JUCE 9
(IRCAM's fork), CMake, C++20. A command line (`Partiels --export`, `--plugin-list`, ...) works without a window.

## Catalog id: `Partiels`

The desktop file is /usr/share/applications/Partiels.desktop (upstream's file name, which its own installer puts in
the same place), so the catalog id that AppStream add-ons name in `<extends>` is **`Partiels`**. Vamp plugin packages
(vamp-plugin-*) can add `<extends>Partiels</extends>` to their metainfo to be offered on its page; not done here
(other recipes are not edited in this batch).

## Source

Tag 3.0.0 (2026-12-08), the latest release (the 3.1.0-devN tags are pre-releases). Submodules at the commits the
tag records, all IRCAM's forks on GitHub (Ircam-Partiels/*):
- JUCE 9c91355b: JUCE 9.0.7 with changes in 7 files (JPEG/PNG loading, popup menus, two macOS files), compared with
  JUCE's 9.0.7 tag archive.
- ircam-vamp-extension 9ba047a7 (IVE, MIT) and vamp-plugin-sdk 0546873a (the Vamp SDK with IVE's patch; not the
  tree's vamp-plugin-sdk, which lacks it).
- llama.cpp 1c71a15b (MIT), md4c 7fc1815a (MIT), hnswlib ca426729 (Apache-2.0).
- In the tag itself: SDIF (IRCAM), tinycolormap, Dependencies/Misc (IRCAM's JUCE helpers).

## Build choices

- PARTIELS_BUILD_TAG=3.0.0: the CMake project() still says 2.6.0; upstream's CI passes the tag the same way.
- Build id: CMake takes it from `git log` of a checkout; the archive has none, so a sed sets the tag's commit,
  a8b819f (the About box and `--version` show "3.0.0 (a8b819f)" as upstream's build does).
- IGNORE_VAMP_PLUGIN_TESTER: VampPlugins/CMakeLists.txt downloads a prebuilt vamp-plugin-tester (glibc) while
  configuring; off, so nothing is downloaded.
- PARTIELS_USE_SCCACHE off.
- **ggml CPU flags**: Partiels sets GGML_NATIVE off, and with it off ggml turns on SSE4.2, AVX, AVX2, BMI2, FMA and
  F16C for every file (INS_ENB): that build dies with "Illegal instruction" on x86-64 CPUs without AVX2. ggml's
  run-time choice between CPU builds (GGML_BACKEND_DL with GGML_CPU_ALL_VARIANTS, as the llama-cpp recipe does)
  needs ggml as shared libraries, and Partiels forces BUILD_SHARED_LIBS off and links ggml into the program. So the
  six flags are turned off: the local model runs on plain x86-64 (SSE2) code, correct everywhere but slower than
  upstream's AVX2 build. Partiels' analysis itself does not use ggml. Whether to patch Partiels for shared ggml
  with variants is a maintainer decision.
- **Web view**: JUCE_WEB_BROWSER is on upstream (NEEDS_WEB_BROWSER: the assistant draws Mermaid diagrams in a
  WebBrowserComponent). On Linux JUCE's CMake needs webkit2gtk-4.1 and gtk+-x11-3.0 at configure time, and the
  program opens libwebkit2gtk-4.1.so.0 and libgtk-3.so.0 with dlopen: webkitgtk-devel and gtk+3-devel to build,
  webkitgtk-libs and gtk+3-libs to run.
- **Network**: JUCE_USE_CURL=0 upstream (all platforms). JUCE's own HTTP client on Linux does not do HTTPS, so
  Partiels' update check, its Vamp plugin downloader and the assistant's model download cannot reach their https://
  addresses; models are found in ~/.cache/huggingface/hub or picked as a file, and Vamp plugins come from packages.
  Kept as upstream.
- JUCE 9 (the fork's base, 9.0.7) handles musl itself; JUCE 9 includes <X11/extensions/XInput2.h> and opens
  libXi.so.6 (libxi-devel, libxi). llama.cpp builds on musl in the tree (llama-cpp). grep of Partiels' sources,
  SDIF, md4c, hnswlib, IVE and the Vamp SDK for execinfo, __GLIBC__, stat64, _NL_: nothing.
- hnswlib's SIMD is chosen by the compiler's own macros (__AVX__ and so on): SSE only at the x86-64 baseline.
- **Layout**: Partiels finds PlugIns/, Preset/, Templates/, Translations/ and Scripts/ beside its executable (from
  /proc/self/exe, so through the link). As upstream's Linux archive and installer (/opt/Partiels), the folder is
  installed whole, in /usr/lib/partiels, with /usr/bin/Partiels a link to it. The embedded Vamp plugins stay in
  /usr/lib/partiels/PlugIns (not /usr/lib/vamp: Partiels would list them twice).
- Tests: upstream's CI runs ctest without a display on Ubuntu: the unit tests (`Partiels --unit-tests`, with IVE's
  example plugin), `--version`, `--help`, and exports of documents with the embedded and Vamp SDK example plugins
  compared with expected CSV/JSON files. Image comparisons need ImageMagick and the relay test Node.js; neither is in
  the build root, so CMake leaves them out. fonts-dejavu is a checkdep for the image exports' text. If a test needs
  something the sandbox lacks, that is where the first build will say so.

## Default audio

Output only (Partiels plays the analysed file; no input). JUCE_JACK and JUCE_ALSA are on; JUCE lists ALSA first
and ALSA's "default" device first, and with no saved settings Partiels calls initialiseWithDefaultDevices(0, N):
PipeWire's default sink through its ALSA plugin. JACK (PipeWire's libjack) is the other choice in the settings.
Nothing changed. Not tested on a running system.

## Desktop entry

Written here (files/Partiels.desktop), same file name as upstream's. Upstream's has `Icon = /opt/Partiels/icon.png`,
`Exec = /usr/bin/Partiels`, no Comment, GenericName or Keywords, and spaces around `=`. Here: Icon=partiels (the
512x512 icon.png in hicolor), `Exec=Partiels %F` (it opens documents and audio files given on the command line),
Comment, Keywords (analysis, spectrogram, pitch, onset, tempo, transcription, speech, voice, vamp, sonic
visualiser, ...) and audio MimeTypes.

## Licences

Partiels: AGPL-3.0-only (LICENSE). The build writes ThirdPartyLicenses.txt with the terms of everything inside
(JUCE AGPL-3.0 and its bundled libraries, the Vamp SDK, IVE, llama.cpp, xxHash, nlohmann/json, md4c, hnswlib,
Mermaid, SDIF, tinycolormap, magic_enum); both are installed. SDIF's COPYING is LGPL-2.1, its source headers say
"version 2 ... or any later version": LGPL-2.0-or-later here.

## Not checked

Nothing was built or compiled (the sources need JUCE's generated headers; the host lacks the X11, GTK and WebKit
headers). The test.toml's `--plugin-list` test assumes the keys contain the library names (partiels-vamp-plugins,
vamp-example-plugins).

## History (newest first)

- 3.0.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
