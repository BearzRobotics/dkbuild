# schrammel-ojd

Schrammel OJD (Janos Buttgereit): a model of a "modern classic" analog guitar overdrive pedal (after the OCD's
schematics): drive, tone, volume, HP/LP switch, with an SVG-drawn pedal as its editor. JUCE 9, CMake; the SVG graphics
are rendered with resvg (Rust) through the author's Resvg4JUCE module. Built here: the VST3 plugin
(`/usr/lib/vst3/OJD.vst3`, product name "OJD").

## Source

Release 0.9.9 (2026-12-12, the latest tag; GitHub JanosGit/Schrammel_OJD). Its submodules, each at the commit the tag
records, come from their own archives:

- Ext/JUCE: ae9ad0d, JUCE's tag 9.0.7.
- Ext/JBPluginBase: JanosGit/PluginBase 256036c (no releases; a submodule pinned by the release), with its Ext/json
  at 55f9368, nlohmann/json's tag v3.12.0.
- Ext/Resvg4JUCE: JanosGit/Resvg4JUCE 3f9fecb (no releases), with its Ext/resvg at b923c75, resvg's tag v0.51.0.

resvg's crates are vendored at fetch time (`cargodeps`) from its Cargo.lock. dkbuild vendors the recipe's first
source, so resvg is listed first and the build runs in its directory: the setup copies resvg (with the laid-in
vendor/ and .cargo/config.toml) into Ext/Resvg4JUCE/Ext/resvg of the plugin's tree and configures that tree with
`cmake -S ../Schrammel_OJD-0.9.9`. Nothing is downloaded at build time (CARGO_NET_OFFLINE).

## Decisions

- **Formats**: upstream's on Linux, VST3 only (its CMakeLists adds AU on macOS and AAX on macOS/Windows; no LV2,
  which docs/audio-plugins.md's row expected). No standalone, so no default-audio question.
- **-mssse3 removed**: Resvg4JUCE adds `-mssse3` as an INTERFACE option of resvg, i.e. to every plugin source. The
  one SSSE3 routine (swapRBSSE, an RGBA channel swap) is under `#if JUCE_INTEL && defined (__SSSE3__)` with a scalar
  fallback, so the sed (checked with a grep) keeps the plugin on the x86-64 baseline at the cost of that fast path.
- **COPY_PLUGIN_AFTER_BUILD=FALSE** (upstream sets TRUE when undefined).
- **musl**: JUCE 9.0.7 carries its own fixes. Rust on FenrirOS builds a musl staticlib with crt-static off (as
  akonadi-search's Rust part); libresvg.a is linked into the VST3 .so.
- **Git version**: JBPluginBase's gitVersion.cmake asks git, which the tarball has not: the settings page shows "N/A".
- **Tests**: upstream has none (`!check`). test.toml loads the VST3 with Carla's scanner.

## AppStream add-on (files/org.fenriros.plugins.SchrammelOJD.metainfo.xml)

Extends the hosts that load VST3 effects: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` and
`org.audacityteam.Audacity3`.

## Checked without a build (2027-01-02)

`clang++ -std=c++17 -fsyntax-only -march=x86-64` (clang 23, musl, libc++; without -mssse3, so the scalar swap) of
the plugin's four .cpp files, jb_plugin_base.cpp and Resvg4JUCE.cpp against JUCE 9.0.7, resvg's C header and the
repository's ALSA/X11/freetype headers, with stand-ins for the generated BinaryData.h and JUCE's plugin defines: no
errors. Not checked: the cargo build of resvg's C API, juceaide, linking.

## Licences

- Schrammel OJD: GPL-3.0-or-later (the file headers); upstream's README: the binaries as distributed are AGPL-3.0
  because of JUCE.
- JUCE 9: AGPL-3.0 (open-source option); its VST3 SDK MIT; zlib, libpng, jpeglib, FLAC/Ogg, HarfBuzz, SheenBidi as
  in other JUCE recipes.
- JBPluginBase: MIT. nlohmann/json: MIT. Resvg4JUCE: MPL-2.0. resvg: MIT OR Apache-2.0 (its crates: MIT/Apache-2.0
  and similar permissive licences).
- Source Code Pro (compiled in): OFL-1.1 (BinaryResources/Fonts/OFL.txt). Grommet icon (settings-option.svg):
  Apache-2.0.
- Installed: every one of those licence files.

## History (newest first)

- 0.9.9 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
