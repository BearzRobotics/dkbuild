# ultramaster-kr106

Ultramaster KR-106 (Kayrock, Karl LaRocca; kayrockscreenprinting/ultramaster_kr106): a 6-voice synthesizer modelled
on the Roland Juno-6, Juno-60 and Juno-106 (dual-mode DSP, per-voice analogue variance, BBD chorus, arpeggiator,
Juno-106 SysEx, 240 factory presets). A JUCE rewrite (2026) of the Ultramaster group's earlier plugin. JUCE 8,
CMake. Built here: the standalone program (/usr/bin/Ultramaster KR-106), the LV2 plugin, the VST3 plugin and the
CLAP plugin (all named "Ultramaster KR-106").

## Source

Release v2.5.13 (2026-05-07, the latest). Upstream's release has only binaries; the recipe takes the tag's archive
and the git submodules at the commits the v2.5.13 tag records: libs/JUCE at 501c076 (JUCE 8.0.12) and
libs/clap-juce-extensions at e1f6789, with its own submodules clap-libs/clap (29ffcc2) and clap-libs/clap-helpers
(a61bcdf). Nothing is downloaded at build time (the CPM call in clap-juce-extensions runs only when it is built on
its own).

## Build choices

- **musl** (four seds, each with a grep): JUCE 8.0.12 predates JUCE's own musl handling (8.0.15 has it): <execinfo.h>
  only where it exists (getStackBacktrace() then returns nothing, as on Android), plain `stat` instead of glibc's
  `stat64` except with glibc, and JUCE's BSD branch for the user's language/region instead of glibc-only
  nl_langinfo keys. The same changes as the noise-suppression-for-voice and proteus recipes, at JUCE 8's file
  names. Checked 2027-01-02: JUCE 8.0.12's juce_core.cpp and the juce_audio_processors headers compile with
  `clang++ -std=c++17 -march=x86-64 -fsyntax-only` on FenrirOS (musl, libc++) after the seds and fail before them
  (execinfo.h). The plugin's own files and JUCE's GUI modules were not compiled (no X11/ALSA headers on the host).
- **KR106_COPY_AFTER_BUILD=OFF** (upstream's option, default ON): otherwise the build copies the plugins into the
  builder's home.
- **CPU**: no intrinsics or -march flags; upstream adds `-ffp-contract=fast -fno-math-errno` to Release builds (no
  CPU requirement). Plain -march=x86-64.
- JUCE_WEB_BROWSER=0, JUCE_USE_CURL=0 upstream (its Makefile's webkit dependency is not needed); JUCE_JACK off (JUCE's
  default). The AU SysEx variant is macOS-only.
- **Formats**: AU is macOS-only; no VST2.

## Default audio output (standalone)

JUCE's StandaloneFilterWindow: with JUCE_JACK off, ALSA (PCM devices) is the default device type and its list
puts "default" first (juce_ALSA_linux.cpp), which is PipeWire. The synthesizer plays to the desktop's default
output without any change; it has no audio input. MIDI inputs are ticked once in the settings dialog.

## Desktop entry (files/ultramaster-kr106.desktop)

Upstream ships none. Written here: Name=Ultramaster KR-106, GenericName=Synthesizer, Exec="Ultramaster KR-106",
Icon=ultramaster-kr106 (resources/img/icon_1024.png, 1024×1024, in /usr/share/pixmaps),
Categories=AudioVideo;Audio;Music;Midi;, Keywords with analog, polyphonic, juno, chorus, arpeggiator.

## AppStream add-on (files/org.fenriros.plugins.KR106.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (Carla Rack/Patchbay), `org.zrythm.Zrythm` (Gjallar) and `org.rncbc.qtractor`.

## Names (maintainer's attention)

"Juno-6/60/106" and "Roland" are Roland's trademarks. Upstream names the program "Ultramaster KR-106" and uses
"Juno" and "Roland" descriptively (README: "emulating the Roland Juno-6, Juno-60, and Juno-106"; the plugin
description JUCE writes into the VST3/LV2 metadata: "Juno-6/60/106 emulation v2.5.13"). The package keeps
upstream's names and texts as shipped; its own texts (summary, desktop Comment, add-on summary) say "modelled on the
Juno-6/60/106" and a keyword "juno", and do not use "Roland". Drop those if the maintainer prefers no trademark in
our own texts.

## Licences

- Ultramaster KR-106: GPL-3.0 (README: "GNU General Public License v3.0"; LICENSE). No file says "or later":
  GPL-3.0-only. THIRD_PARTY_LICENSES (installed) lists what JUCE bundles.
- JUCE 8.0.12: AGPL-3.0 (its open-source option; THIRD_PARTY_LICENSES says so too), so the binaries as distributed
  are under AGPL-3.0 as well (GPL-3.0 section 13). JUCE's bundled code: VST3 SDK (MIT), LV2 SDK (ISC), HarfBuzz
  (MIT), SheenBidi (Apache-2.0), zlib (Zlib), libpng (Libpng), libjpeg (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- clap, clap-helpers, clap-juce-extensions: MIT.
- Segment14 font (resources/fonts, compiled in): OFL-1.1 (OFL.txt beside it; Paul Flo Williams).
- The licence files are installed in /usr/share/licenses/ultramaster-kr106/.

## History (newest first)

- 2.5.13 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
