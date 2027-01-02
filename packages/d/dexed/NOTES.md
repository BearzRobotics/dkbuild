# dexed

Dexed (Pascal Gauthier, asb2m10/dexed): a multi-format FM synthesizer closely modelled on the Yamaha DX7, with
the msfa engine (Google's music-synthesizer-for-android), OPL and MkI engines, DX7 SysEx cartridge manager,
microtuning (Scala/KBM, MTS-ESP) and MPE. JUCE 8, CMake. Built here: the standalone program (/usr/bin/Dexed), the
VST3 plugin (/usr/lib/vst3/Dexed.vst3) and the CLAP plugin (/usr/lib/clap/Dexed.clap).

## Source

Release v1.1.1 (2026-11-27, the latest; not the rolling "Nightly" release). The release asset
dexed-source-c314161.tar.gz is the git tree with its submodules (JUCE 8.0.17, clap-juce-extensions with clap and
clap-helpers, tuning-library, surgesynthteam_tuningui, MTS-ESP); its sha256 matches upstream's
artifact_sha256sum.txt. Nothing is downloaded at build time.

## Formats

Upstream's source/CMakeLists.txt builds Standalone and VST3 (AU on macOS) through JUCE and CLAP through
clap-juce-extensions; the Linux release zip has the same three. **No LV2**: upstream does not offer it (JUCE 8
could build one, but that would need an LV2 URI and format added to upstream's target: a change of the plugin's
identity that upstream has not made; maintainer's call if wanted). Ardour and Carla load VST3 (Carla also CLAP), so
nothing is lost for those hosts. No VST2 (needs Steinberg's withdrawn SDK).

## Build choices

- `COPY_PLUGIN_AFTER_BUILD TRUE` → FALSE (sed + grep): otherwise the build copies the plugins into the builder's
  ~/.vst3 and ~/.clap; upstream's CI asks for FALSE on the command line, which the explicit TRUE overrides.
- **JACK** (sed + grep): upstream sets JUCE_JACK from `find_package(Jack QUIET)`, which never succeeds (no
  FindJack.cmake in the tree, no CMake config from JACK or PipeWire), so even upstream's builds have no JACK. JUCE
  needs only <jack/jack.h> and opens libjack.so.0 at run time; the recipe finds it with
  `pkg_check_modules(Jack REQUIRED jack)` (PipeWire's jack.pc, pipewire-devel), which sets the same Jack_FOUND.
- Upstream's JUCE options, kept: JUCE_WEB_BROWSER=0 and JUCE_USE_CURL=0 (no WebKit, no libcurl; Dexed uses
  neither), JUCE_ALSA=1, JUCE_USE_FLAC/OGGVORBIS and JUCE's bundled zlib/libpng/libjpeg (JUCE defaults).
- BUILD_ID=1.1.1 as upstream's release CI (the About box shows it; without it "DEVBUILD").
- **LTO**: JUCE's `juce_recommended_lto_flags`, which upstream links, add `-flto` to Release builds (full LTO with
  clang). Left as upstream; if the link fails or crashes (cf. bibletime, podofo), drop that target from
  source/CMakeLists.txt's target_link_libraries with a sed.
- CPU: no SIMD code of its own on x86 (msfa's NEON kernel is ARM-only); JUCE uses SSE2 only. Plain -march=x86-64.
- musl: JUCE 8.0.17 already handles musl (execinfo.h with __has_include, stat64 and the nl_langinfo locale keys
  only with __GLIBC__); no change needed.

## Default audio (standalone)

The standalone is JUCE's StandaloneFilterWindow. JUCE lists device types ALSA, then JACK; the first type with
devices is chosen, and JUCE's ALSA type lists "default" first for output and input (juce_ALSA_linux.cpp, "make
sure the default device is listed first"). ALSA's "default" PCM is PipeWire (pipewire's ALSA configuration), so
Dexed plays to the desktop's default output without any change. JACK (PipeWire's libjack) is the other choice in
Options → Audio/MIDI Settings. MIDI inputs are not opened automatically on Linux (JUCE opens them automatically
only on Android/iOS): the user ticks the MIDI keyboard there once; the choice is saved.

## Desktop entry (files/dexed.desktop)

Upstream ships no Linux desktop entry. Written here: Name=Dexed, GenericName=FM Synthesizer, Comment=FM
synthesizer, Exec=Dexed, Icon=dexed (assets/ui/dexedIcon.png, 512×512, installed in hicolor/512x512),
Categories=AudioVideo;Audio;Music;Midi;, Keywords=synthesizer;synth;FM;DX7;music;MIDI;plugin;.

## AppStream add-on (files/org.fenriros.plugins.Dexed.metainfo.xml)

Extends `ardour9` (Ardour loads VST3 instruments) and `carla` (Carla hosts VST3 and CLAP). Not Audacity (it hosts
effects, not instruments). It also extends `lmms`: LMMS (1.2.2 built with Carla: its Carla Rack and Carla Patchbay instruments host LV2, VST2 and VST3 plugins).

## Cartridges (maintainer's call)

assets/builtin_pgm.zip is compiled into the binary (JUCE binary data) and unpacked on first start into
~/.local/share/DigitalSuburban/Dexed/Cartridges: Dexed_01.syx (the initial programs: PluginData.cpp loads it at
start-up, so it cannot simply be left out) and SynprezFM_01–32.syx (Jean-Marc Desprez's SynprezFM compilation;
README credits the programs to Dave Benson, Frank Carvalho, Tim Conrardy, Jack Deckard, Chris Dodunski, Tim
Garrett, Hitaye, Stephan Ibsen, Christian Jezreel, Narfman, Godric Wilkie). They carry no licence of their own; they
are in upstream's GPL-3.0 repository and release and have shipped with Dexed since 2014. Kept as upstream ships them,
since removing them means changing the program. If the maintainer wants them out, the SynprezFM ones can be removed
from the zip in setup (`python3 -I` or `zip -d assets/builtin_pgm.zip 'SynprezFM_*'`; PluginData.cpp only unpacks what
is there), leaving Dexed_01.syx, which start-up needs.

## Licences

- Dexed: GPL-3.0-or-later (LICENSE, file headers); msfa (source/msfa): Apache-2.0; EngineOpl (from PPPlay):
  GPL-3.0-or-later; the low-pass filter from OB-Xd (GPL-3); ValueTreeDebugger: MIT.
- JUCE 8.0.17: AGPL-3.0 (its open-source option), so the binaries as distributed are under AGPL-3.0 too (GPL-3.0
  section 13 allows the combination). JUCE's bundled code: VST3 SDK (MIT), HarfBuzz (MIT), SheenBidi (Apache-2.0),
  zlib (Zlib), libpng (Libpng), libjpeg (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- clap, clap-helpers, clap-juce-extensions, tuning-library, surgesynthteam_tuningui: MIT. MTS-ESP client: 0BSD.
- Fonts compiled in (assets/ui/NotoSans-*.ttf): OFL-1.1.
- The licence files are installed in /usr/share/licenses/dexed/.

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: Ardour plugins): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
