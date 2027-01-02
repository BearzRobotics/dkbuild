# chow-tape-model

ChowTapeModel ("CHOW Tape", Jatin Chowdhury; repository AnalogTapeModel): a physical model of an analogue
reel-to-reel tape machine, first after the Sony TC-260 (DAFx 2019 paper): tape hysteresis (solved with RK2/RK4,
Newton-Raphson or a neural "STN" model), tape compression, playhead loss, wow and flutter, chew and degradation, input
filters, mid/side, mix groups linking instances. JUCE 6.1 (the LV2 porting project's fork), CMake, chowdsp_utils,
RTNeural, foleys_gui_magic. Built here: LV2 (/usr/lib/lv2/CHOWTapeModel.lv2, URI
https://github.com/jatinchowdhury18/AnalogTapeModel), VST3 (/usr/lib/vst3/CHOWTapeModel.vst3), CLAP
(/usr/lib/clap/CHOWTapeModel.clap, id org.chowdsp.CHOWTapeModel) and the standalone program /usr/bin/CHOWTapeModel
with a desktop entry the recipe adds. The package is named after the upstream product name (ChowTapeModel) as
docs/audio-plugins.md lists it.

## Source

v2.11.4 (2023-11-05) is the latest release (the repository has had commits since, no release). Its GitHub assets are
installers, so the tag's archive is used, with every git submodule (under Plugin/modules) at the commit the tag
records, each a `source` entry with its sha256: JUCE ebbe26fd (the LV2 porting project's fork,
github.com/lv2-porting-project/JUCE, JUCE 6.1.6 with an LV2 wrapper), RTNeural 0ec5023f with its own submodule xsimd
31298c88, chowdsp_utils 39851f12 (1.3.0 development tree), clap-juce-extensions 5f369ad2 with its clap 41964fa3 and
clap-helpers 41e10864, foleys_gui_magic bf569465 (Chowdhury's fork). Nothing is downloaded at build time (the CPM call
in clap-juce-extensions is for its own examples).

chowdsp_utils carries header-only copies of other libraries inside its modules (xsimd, gcem, Boost.PFR,
nlohmann/json, moodycamel's queues, rocket); the build takes them from there, with no switch for the system's copies.

## Build choices

- **musl/libc++ (JUCE 6.1.6 fork)**: the changes the proteus (JUCE 7) and vitalium (JUCE 6) recipes make:
  `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of
  glibc-only nl_langinfo keys, the unused AudioPluginInstance template constructor that clang 19+ rejects removed,
  `-include type_traits` (std::alignment_of in juce_AudioSampleBuffer.h). Each sed is followed by a grep.
- **Update check off**: upstream builds with CHOWDSP_AUTO_UPDATE=1: when the editor opens, the plugin asks
  api.github.com for the latest release and shows an "update available" screen that links to upstream's download
  page. Packages are updated by apk, and nothing is sent without the user asking: CHOWDSP_AUTO_UPDATE=0 (upstream's
  own switch, one sed + grep). **Maintainer's call**: drop that sed to keep it. The settings menu's links (GitHub,
  the manual online) open the browser only when clicked.
- The fork's LV2 build writes the .ttl files after linking by running its lv2_ttl_generator on the plugin (which
  loads the plugin in the build, no display needed); it needs the system's LV2 headers at their old lv2plug.in
  paths, which lv2-devel 1.18 installs.
- **CPU**: no flags upstream; RTNeural's xsimd backend (forced on) follows the compiler's target (SSE2 at
  -march=x86-64).
- **Formats**: upstream's Linux list (VST3, Standalone, LV2) plus CLAP (CHOWTAPE_BUILD_CLAP, on by default). AU is
  macOS only; VST2 and AAX need Steinberg's and Avid's SDKs, which are not present.
- **Tests**: BUILD_HEADLESS=ON builds the headless program (Plugin/build/ChowTapeModel, not installed), and `check`
  runs its JUCE unit tests as upstream's CI does (`--unit-tests --all` there) except SpeedTest, which fails when 500
  blocks of 512 samples take more than 5 s of wall-clock time: a busy build machine is not a test of the plugin.
- The build records the build machine's host name (cmake_host_system_information FQDN, VersionInfo.cmake) and git's
  branch and commit (placeholders "git-no-branch"/"git-no-commit" without a checkout) in the plugin's diagnostic info.
  Left as upstream; the sandbox's host name is the same on every build.
- No install rules upstream (Plugin/Installers copy the artefacts): the recipe copies the LV2 bundle, VST3 bundle,
  CLAP file and the standalone, and installs the PDF manual. Icon: Plugin/Source/GUI/Assets/logo.png (756x756, no
  SVG upstream) as /usr/share/pixmaps/chow-tape-model.png.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. JUCE 6.1 lists the ALSA device type first (ALSA, then JACK; upstream sets JUCE_JACK=1)
and ALSA's "default" device first (juce_linux_ALSA.cpp), i.e. PipeWire's default source and sink; JACK (PipeWire's
libjack, pipewire-libs) is the other choice in the settings. As an effect with an input, JUCE starts with the input
muted ("Mute audio input", against feedback through speakers): the user unticks it once. No change. Not tested on a
running system.

## Licences

ChowTapeModel: GPL-3.0 (LICENSE; the iOS build is also MPL-2.0, which does not concern this package; no "or later" in
the sources: GPL-3.0-only). JUCE 6.1: GPL-3.0 (its open-source option; juce_core, juce_events, juce_audio_basics and
juce_audio_devices are ISC), with the VST3 SDK (GPL-3.0 option), zlib (Zlib), libpng (Libpng), jpeglib (IJG), FLAC
and Ogg Vorbis (BSD-3-Clause). chowdsp_utils: per module, BSD-3-Clause or GPL-3.0 (LICENSE.md); bundled in it: xsimd
(BSD-3-Clause), gcem (Apache-2.0), Boost.PFR (BSL-1.0), nlohmann/json (MIT), moodycamel (BSD-2-Clause), rocket
(public domain). RTNeural, xsimd: BSD-3-Clause. clap, clap-helpers, clap-juce-extensions: MIT.

**foleys_gui_magic** (the GUI builder; Chowdhury's fork of Foleys Finest Audio's module): the copy at this commit
carries Foleys' old "dual licence" text: free "for non commercial projects under the terms of the BSD 3-Clause
License", and a paid licence "to use this project in paid products". ChowTapeModel is free software and FenrirOS is
not a paid product, so the BSD-3-Clause terms apply here. Foleys relicensed the project on 2023-07-27 (commit
4f83f1e0, "Updated license to BSD V2") to plain BSD-3-Clause, "free to use of any charge", with a copyright line
"2019-2023" covering the years this code was written in; the fork at this commit predates that change. Written on
that reading; **maintainer's call** (the same question as the other non-commercial clauses in docs/audio-plugins.md,
though here the copyright holder has since dropped it). The licence files are in /usr/share/licenses/chow-tape-model/.

## Add-on

files/org.fenriros.plugins.ChowTapeModel.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm. The desktop file
(chow-tape-model.desktop) has Keywords=tape;tape saturation;analogue;analog;saturation;distortion;wow;flutter;
hysteresis;reel-to-reel;lo-fi;ChowDSP;.

## History (newest first)

- 2.11.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the BSD-3-Clause reading of foleys_gui_magic is fine.
