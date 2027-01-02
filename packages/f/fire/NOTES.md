# fire

Fire (Blue Wings Music, by jerryuhoo): a multiband distortion and modulation effect. Up to four bands,
each with its own chain of drive (analogue-style tube, tape, diode and waveshaper modes, fuzz, rectifiers, Lo-Fi
bit/rate reduction), compressor, OTT, width, dynamic EQ, delay, reverb, chord resonator and a granular module
adapted from Mutable Instruments' Clouds; LFOs, envelope followers with sidechain, macros, MIDI CC control, presets
and four skins. JUCE 9.0.3, CMake (Pamplejuce). Built here: LV2 (/usr/lib/lv2/Fire.lv2, URI
https://www.bluewingsmusic.com/fire), VST3 (/usr/lib/vst3/Fire.vst3) and CLAP (/usr/lib/clap/Fire.clap, id
com.bluewingsmusic.Fire). The user manuals (Markdown, six languages, with screenshots) are in
/usr/share/doc/fire/docs/manual.

## Licence decision (2027-01-02, the maintainer)

Ship Fire as upstream does, with its artwork under CC BY-NC-SA 4.0 (ART_LICENSE.md): the same decision as for
Cardinal. The artwork (assets/: the Fire and Blue Wings logos, the tube, tape-reel and walnut images) is compiled
into every plugin binary (Pamplejuce's Assets.cmake embeds all of assets/ as BinaryData), so it cannot be left out
without changing the program. `license` lists CC-BY-NC-SA-4.0 and ART_LICENSE.md is installed in
/usr/share/licenses/fire beside the AGPL.

**For the maintainer (not covered by the decision above)**: README.md §7 also says "Do not use the name 'Fire',
'Wings', or '羽翼深蓝Wings' for marketing or to name any distribution of binaries built with this source", and asks
for e-mail contact for commercial use. That reads as a trademark reservation (AGPL §7(e) allows declining trademark
rights), and the package and plugins carry upstream's name "Fire" unchanged, as other distributions of the plugin
do. Say if the package should be renamed or left out.

## Source

Tag v2.1.1 (2026-12-11), the latest release; its GitHub assets are binaries and PDF manuals. Submodules at the commits
the tag records: JUCE be29c814 (JUCE's tag 9.0.3, the tag archive), cmake 2ab99c7e (the author's fork of Pamplejuce's
cmake-includes), modules/clap-juce-extensions ea834dfd with its clap-libs/clap (df8f16c6) and clap-libs/clap-helpers
(7b53a685). .gitmodules still lists modules/melatonin_inspector, but the tag carries it as plain files (MIT), not a
submodule. What the configure would download is a source: CPM.cmake 0.40.2 (cmake/CPM.cmake downloads it with an
expected sha256, the same as the release asset's) and Catch2 3.8.1 (cmake/Tests.cmake's CPMAddPackage).

## Build choices

- **JUCE patch**: upstream applies cmake-overrides/juce-9.0.3-callback-safety.patch (lifetime guards in JUCE's
  Button, Component and Slider callbacks) at configure time with `git apply` in the JUCE submodule, after checking
  with `git rev-parse` that JUCE is at be29c814; the archive is no git checkout. setup applies the same patch with
  patch(1), proves it with a reverse dry run, and drops the include of JuceCallbackSafety.cmake. The second override,
  JuceWebpClang.cmake, does nothing off Windows and stays. ClapTail.cmake and ClapGui.cmake rewrite a build-directory
  copy of the CLAP wrapper (CMake string edits, no git) and stay as upstream.
- **Offline configure**: the pinned CPM.cmake is put at build/cmake/CPM_0.40.2.cmake, where file(DOWNLOAD) finds it
  with the expected checksum and downloads nothing; Catch2 comes from its archive through CPM_Catch2_SOURCE;
  FETCHCONTENT_FULLY_DISCONNECTED=ON makes any other download an error. melatonin_inspector's FetchContent of JUCE
  runs only when it is the top-level project; clap-helpers' CPM only with its download/test options (off).
  FIRE_INSTALL_PLUGINS=OFF: on by default in Release, it copies the plugins into $HOME's plugin folders.
- **Formats**: upstream's CMake list is AU VST3 (JUCE drops AU on Linux), plus CLAP through clap-juce-extensions;
  upstream's Linux release zip has VST3 and CLAP. **LV2 added**: upstream's Projucer project (Fire.jucer) builds AU,
  LV2 and VST3 and names the LV2 URI https://www.bluewingsmusic.com/fire; the CMake build gets LV2 with that same
  URI (two-line sed), so Ardour, Qtractor and Carla sessions match the Projucer build's plugin. JUCE runs
  juce_lv2_helper at build time to write the .ttl files; the install step checks manifest.ttl.
- **No standalone program**: upstream builds none (neither CMake nor Fire.jucer lists Standalone), so there is no
  default-audio question; the plugins open no audio device.
- **Targets**: only Fire_VST3, Fire_LV2, Fire_CLAP and FireClapSmoke are built. Upstream's Catch2 suite (Tests, 211
  files, and Benchmarks) is configured but not built: its CI runs it under Xvfb with openbox, and the editor tests
  (64 of the 211 files use the editor) need an X display and a window manager, which the build
  sandbox does not have.
- **check**: upstream's own CTest "CLAP load, audio and state roundtrip" (tools/validation/ClapSmoke.cpp): it
  dlopens the built Fire.clap, runs audio through it and restores its state into a fresh instance. Its GUI part is
  Windows-only. Run directly (not through ctest, whose Catch2 discovery would look for the unbuilt Tests program).
- **Compiler flags**: no -march or SIMD flags upstream. Pamplejuce's SharedCodeDefaults adds -Ofast for Release;
  Fire's CMakeLists adds -O3 -fno-fast-math after it (Fire checks for NaN/Inf), as upstream.
- JUCE 9.0.3 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__). Fire's own sources: no execinfo, __GLIBC__, stat64 or _NL_; GranularAudioIO.cpp uses
  syscall(SYS_renameat2) on Linux, which musl's <sys/syscall.h> defines.
- **Network**: the editor checks GitHub's API for a newer release when it opens ("Auto-check for updates on
  startup", on by default in Settings). JUCE_USE_CURL=0 upstream, and JUCE's Linux HTTP code without curl takes only
  http:// URLs, so the https request fails before any connection: no traffic, on upstream's Linux builds too. The
  links in the editor open the browser only when clicked. JUCE_WEB_BROWSER=0.
- packaging/EULA is Pamplejuce's template text for the Windows installer; not used or shipped.

Checked on the host (2027-01-02; clang 23.1.8, musl, libc++, the repository's alsa-lib, freetype, fontconfig, X11 and
libXi headers): the recipe's setup script followed by the configure, run with the network cut off (`unshare -n`),
applies the JUCE patch, finds CPM and Catch2 offline, builds juceaide and writes the build files with
JucePlugin_Build_LV2=1; all 47 .cpp files of Source/, the generated CLAP wrapper and ClapSmoke.cpp pass
`-fsyntax-only -march=x86-64` with the configure's own compile commands (warnings only, among them clang's
deprecation of -Ofast). Not checked: JUCE's own modules (juceaide compiled juce_core, juce_events and juce_graphics), linking,
the LV2 helper, the smoke test, the build.

## AppStream add-on (files/org.fenriros.plugins.Fire.metainfo.xml)

Extends the hosts that load LV2, VST3 or CLAP effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

- Fire: AGPL-3.0 (LICENSE.md; the sources carry no "or later" notice, so AGPL-3.0-only). Artwork: CC BY-NC-SA 4.0
  (ART_LICENSE.md, see the decision above).
- Source/DSP/Clouds/vendor (Clouds and stmlib subset, Emilie Gillet): MIT (Source/DSP/Clouds/LICENCE).
- melatonin_inspector: MIT.
- JUCE 9: AGPL-3.0 (the open-source option); its VST3 SDK MIT; LV2 headers ISC; zlib, libpng, jpeglib (Zlib,
  libpng-2.0, IJG); libwebp BSD-3-Clause; HarfBuzz and lunasvg MIT; SheenBidi Apache-2.0. clap, clap-helpers,
  clap-juce-extensions: MIT. Catch2 (BSL-1.0) is only configured, not built or shipped.

## History (newest first)

- 2.1.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: ship Fire with its CC BY-NC-SA 4.0 artwork, as upstream does (as Cardinal).
- 2027-01-02, the maintainer: keep the name "fire". The README's naming request (section 7) is not part of the licence, and the package stays open source and non-commercial, as ALT Linux (Fire-plugin) and openSUSE multimedia:proaudio (Fire) ship it.
