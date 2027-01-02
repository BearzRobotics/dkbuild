# chow-kick

ChowDSP's ChowKick (Jatin Chowdhury): a kick drum synthesizer after old drum machine circuits. A MIDI note triggers a
pulse of adjustable size and shape, which rings a resonant filter (wave digital filter models) tuned to a fixed
frequency or to the note; with noise, a tone control and portamento, and Scala/MTS-ESP microtuning. JUCE 7, CMake,
chowdsp_utils, chowdsp_wdf, foleys_gui_magic. Built here: LV2 (/usr/lib/lv2/ChowKick.lv2, URI
http://github.com/Chowdhury-DSP/ChowKick), VST3 (/usr/lib/vst3/ChowKick.vst3), CLAP (/usr/lib/clap/ChowKick.clap,
id org.chowdsp.ChowKick) and the standalone program /usr/bin/ChowKick with a desktop entry the recipe adds.

## Source

v1.2.0 (2023-01-16) is the latest release; its GitHub assets are installers, so the tag's archive is used, with
every git submodule at the commit the tag records, each a `source` entry with its sha256: JUCE 4e68af7f (JUCE's tag
7.0.4), chowdsp_utils 898d649f (2.0.0 development tree), chowdsp_wdf 36b57755, clap-juce-extensions cf93cac7 with
its clap af1e05ce and clap-helpers f0b68023, foleys_gui_magic 90ecb112 (Chowdhury's fork), ODDSound's MTS-ESP
803c3aab (modules/oddsound-mts/MTS-ESP), Surge's tuning-library b3069450. Nothing is downloaded at build time (the
CPM calls in chowdsp_wdf and clap-juce-extensions are for their own tests and examples).

chowdsp_utils carries header-only copies of other libraries inside its modules (xsimd, gcem, Boost.PFR,
nlohmann/json, magic_enum, nameof, moodycamel's queues, rocket, types_list); the build takes them from there, with no
switch for the system's copies.

## Build choices

- **clang and chowdsp_utils**: Rectangle::removeFromTop/removeFromLeft (chowdsp_GraphicsHelpers.h) read `r.h` and
  `r.w`, members the struct does not have (it has height and width). Older clang let it pass in a template nothing
  instantiates; current clang (23 here) looks names of the current instantiation up at once and stops. One sed to the
  intended names, with a grep (found by compiling the sources with the host's clang, -fsyntax-only).
- **musl/libc++ (JUCE 7.0.4)**: the changes the proteus and vaporizer2 recipes make: `<execinfo.h>` only where it
  exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of glibc-only nl_langinfo keys,
  the unused AudioPluginInstance template constructor that clang 19+ rejects removed, `-include type_traits`
  (std::alignment_of_v in juce_AudioSampleBuffer.h). Each sed is followed by a grep.
- **MTS-ESP** (CHOWKICK_BUILD_WITH_MTS, on upstream): ODDSound's client library, compiled in. It tunes the synth from
  an MTS-ESP "master" plugin when one runs, by opening /usr/local/lib/libMTS.so with dlopen (ODDSound's own,
  closed-source library, not packaged); without it, the client does nothing. Kept, as upstream; Scala tunings work
  without it (tuning-library).
- **CPU**: no flags upstream; chowdsp's xsimd follows the compiler's target (SSE2 at -march=x86-64).
- **Formats**: upstream's Linux list (VST3, Standalone, LV2) plus CLAP (CHOWKICK_BUILD_CLAP, on by default). AU is
  macOS only; VST2 needs Steinberg's SDK, which is not present. OpenGL (CHOWDSP_ENABLE_OPENGL) is off on Linux
  upstream.
- No test suite upstream (src/headless only takes screenshots; it is built, as upstream, and not installed):
  `!check`.
- No network code (no update check); the menu's GitHub link opens the browser only when clicked.
- No install rules upstream: the recipe copies the LV2 bundle, VST3 bundle, CLAP file and the standalone. Icon:
  res/logo.svg as hicolor/scalable/apps/chow-kick.svg.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. JUCE 7.0.4 lists the ALSA device type first (ALSA, then JACK; upstream sets
JUCE_JACK=1) and ALSA's "default" device first (juce_linux_ALSA.cpp), i.e. PipeWire's default sink: ChowKick plays
to the desktop's default output with no change. It has no audio input. MIDI inputs are not opened automatically on
Linux: the user ticks the keyboard once in Options → Audio/MIDI Settings (saved). Not tested on a running system.

## Licences

ChowKick: BSD-3-Clause (LICENSE). Compiled with JUCE 7 under its open-source option, GPL-3.0 (juce_core, juce_events,
juce_audio_basics and juce_audio_devices ISC), and with chowdsp_utils modules some of which are GPL-3.0: the
binaries as distributed are under GPL-3.0 (BSD-3-Clause combines with it). JUCE brings the VST3 SDK (GPL-3.0
option), zlib (Zlib), libpng (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause). chowdsp_utils: per module,
BSD-3-Clause or GPL-3.0 (LICENSE.md); bundled in it: xsimd (BSD-3-Clause), gcem (Apache-2.0), Boost.PFR (BSL-1.0),
nlohmann/json, magic_enum, nameof (MIT), moodycamel (BSD-2-Clause), rocket (public domain). chowdsp_wdf:
BSD-3-Clause. clap, clap-helpers, clap-juce-extensions, tuning-library: MIT. MTS-ESP's client: 0BSD (ODDSound's
permission notice without conditions).

**foleys_gui_magic**: the copy at this commit carries Foleys' old "dual licence" (BSD-3-Clause "for non commercial
projects", a paid licence "to use this project in paid products"); Foleys relicensed the project to plain
BSD-3-Clause on 2023-07-27 (commit 4f83f1e0), copyright "2019-2023". Written on the reading that the BSD-3-Clause
terms apply (ChowKick is free software, FenrirOS is no paid product); **maintainer's call**. The chow-tape-model
NOTES.md has the details. Licence files are in /usr/share/licenses/chow-kick/.

## Add-on

files/org.fenriros.plugins.ChowKick.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor and
org.zrythm.Zrythm (hosts that load instruments; not Audacity, effects only). The desktop file (chow-kick.desktop) has
Keywords=drums;kick;bass drum;drum machine;808;synthesizer;synth;percussion;instrument;MIDI;ChowDSP;.

## History (newest first)

- 1.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the BSD-3-Clause reading of foleys_gui_magic is fine.
