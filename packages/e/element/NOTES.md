# element

Element (Kushview): a modular audio plugin host. Plugins (LV2, VST3, CLAP, and Element's own nodes: MIDI tools,
audio routing, Lua DSP scripts) are placed in graphs and wired together; graphs nest, and a session holds several.
JUCE 8, CMake. Built here: the program `element`, and the plugin versions "Element" (instrument) and "Element FX"
(effect) as LV2, VST3 and CLAP, so the same graphs run inside a DAW.

## Source

Release 1.2.0 (GitHub kushview/element, tag 1.2.0, 2026-08-05; the release has no assets, so the tag's archive).
Everything the build would fetch is a source entry:

- JUCE 8.0.13: cmake/FindJUCE.cmake's ELEMENT_JUCE_VERSION (FetchContent from git); given to CMake as
  FETCHCONTENT_SOURCE_DIR_JUCE.
- sol2 at c1f95a773c6f8f4fde8ca3efe872e7286afe4444 (2025-03-07): cmake/FindSol2.cmake's ELEMENT_SOL2_REVISION,
  given as FETCHCONTENT_SOURCE_DIR_SOL2. Element asks for sol2 4.0.0 (find_package first), which has no release
  (the last is v3.5.0); this commit's CMakeLists says 4.0.0. It is part of Element's release as upstream pins it, the
  way JUCE is, not a snapshot of Element. sol2 is header-only; not a system package in the tree.
- deps/clap-juce-extensions (a git submodule, empty in the archive) at the tag's commit 645ed2fd, and its
  submodules clap (df8f16c6) and clap-helpers (7b53a685): copied into the tree in setup, since src/CMakeLists.txt
  names deps/clap-juce-extensions/clap-libs/... directly.

Lua 5.4 is bundled in src/lua/src and compiled into Element's internal library (sol2 binds it); it stays bundled:
Element's CMake has no switch for a system Lua and links it statically into the program and each plugin, and
swapping it would be an upstream-source change for no gain. Boost is the system's (headers only).

## Decisions

- **Plugins on** (ELEMENT_BUILD_PLUGINS, off by upstream's default): LV2, VST3 and CLAP of "Element" and
  "Element FX". AU is macOS only; the AU-only "Element MFX" is not built on Linux. VST2: off (needs Steinberg's
  withdrawn VST2 SDK, not redistributable).
- **Updater off** (upstream's default; Sparkle/WinSparkle only exist for macOS/Windows).
- **JACK**: cmake/FindJack.cmake finds PipeWire's jack.pc (pipewire-devel), so ELEMENT_USE_JACK=1 and Element's own
  JACK device type is built; it opens libjack with dlopen at run time (PipeWire's, in pipewire-libs).
- **curl**: Element turns on JUCE_USE_CURL with JUCE_LOAD_CURL_SYMBOLS_LAZILY: JUCE opens libcurl.so(.4) with dlopen
  when something asks for a URL (the Kushview account sign-in, which only runs when the user starts it or a token
  was stored). curl is a rundep, curl-devel a builddep for the headers.
- **Strays removed**: the bundled JUCE, clap and clap-helpers have install rules that CMake runs even though they are
  added EXCLUDE_FROM_ALL (JUCE's CMake package, modules and juceaide; clap's and clap-helpers' headers, CMake and
  pkg-config files). The install step removes them and checks that only bin/element, the plugin directories and
  share/ remain. sol2's are turned off with SOL2_ENABLE_INSTALL=OFF.
- **CPU flags**: no -march/-msse in Element, sol2 or clap-juce-extensions; JUCE chooses SSE2 itself.
- **Tests**: upstream's Boost.Test runner (46 ctest cases, header-only Boost.Test), headless; HOME points into the
  build tree for its settings file. The PluginScanner crash/hang cases are opt-in upstream
  (EL_TEST_SCANNER_INTEGRATION=1) and stay off. If a case needs an X display, that is the place to look.
- **Version string**: the build number comes from git; without a checkout the hash is "unknown" and the build number
  0 (upstream's fallback). Nothing to write.
- **Name**: `element` is free in the tree; `element-desktop` (the Matrix client) installs element-desktop.desktop,
  /usr/bin/element-desktop and an element-desktop icon, so the files do not clash.

## Default audio input and output

First run (no "devices" entry in the settings file): Application::setupAudioEngine calls JUCE's
AudioDeviceManager::initialiseWithDefaultDevices(128, 128). DeviceManager::createAudioDeviceTypes adds ALSA first
(JUCE's PCM-device type, not "ALSA HW"), then Element's own JACK type, so the default type is ALSA, whose device
list puts "default" first (juce_ALSA_linux.cpp) for output and input: ALSA's "default" PCM is PipeWire. So Element
plays to and records from the desktop's default devices; nothing names hw:0. The JACK type (PipeWire's libjack) is
the other choice in the audio settings; it connects its ports only to the client the user picks in that dialog (JUCE's
client-as-device model), no system:playback_N names are hard-coded (checked: src/engine/jack.cpp). Input is opened
as well as output: it is a host, and effect graphs need an input. Nothing to change in the package. Not checked on a
running system.

## Catalog id

The program's desktop file is element.desktop (data/element.desktop.in, installed by CMake), so its catalog id is
**`element`**. Add-ons that could extend it later: every plugin pack Element loads, i.e. the LV2, VST3 and CLAP packs
(surge-xt, x42-plugins, lsp-plugins, zam-plugins, dragonfly-reverb, the B.* plugins, ...), by adding
`<extends>element</extends>` to their metainfo. Not LADSPA/DSSI (Element does not host them) and not VST2 (not built).
No recipe was changed for this: the maintainer decides. No AppStream metainfo upstream for the program itself.

Element's plugin versions ship their own add-on, files/org.fenriros.plugins.Element.metainfo.xml, extending
`ardour9`, `carla`, `org.rncbc.qtractor`, `lmms` (LMMS 1.2.2 hosts LV2/VST3 through Carla) and `org.zrythm.Zrythm`
(Gjallar loads LV2/VST3/CLAP). Not Audacity: Element FX in an Audacity effect chain is possible but of little use.

## Desktop entry

Name=Element; GenericName=Audio Plugin Host; Categories=AudioVideo;Audio;Midi;Sequencer;
Keywords upstream audio;midi;plugin;host;daw;vst;lv2; the recipe adds clap;vst3;effects;instrument;modular;music;.
MimeType names application/x-element-session and application/x-element-graph, but upstream ships no shared-mime-info
XML for them; not added.

## Licences

- Element: GPL-3.0-or-later (LICENSES/, REUSE.toml). Roboto (data/fonts, embedded): Apache-2.0. Images, sessions,
  docs: CC0-1.0. Bundled Lua 5.4: MIT. LICENSES/ also holds ISC (the LV2 pieces).
- JUCE 8.0.13: AGPL-3.0 (the open-source option), so the program and plugins as distributed are under AGPL-3.0 as
  well (GPL-3.0 section 13). JUCE's bundled pieces: VST3 SDK (MIT), LV2/lilv/serd/sord/sratom (ISC), zlib (Zlib),
  pnglib (Libpng), sheenbidi (Apache-2.0).
- sol2, clap, clap-helpers, clap-juce-extensions: MIT.
- Boost.Test is used only in the test runner (not installed).

## Not checked

Nothing was built or compiled (no syntax check: the sources need JUCE's generated headers from a CMake run). musl:
no glibc-only calls found by grep (execinfo, __GLIBC__, stat64). libc++: not checked.

## History (newest first)

- 1.2.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
