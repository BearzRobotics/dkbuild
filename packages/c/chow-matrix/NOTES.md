# chow-matrix

ChowMatrix (Jatin Chowdhury, ChowDSP): a delay effect made of a tree of delay lines that the user grows on a canvas;
each node has its own delay time, feedback, panning, pitch, diffusion, distortion, reverse and delay mode (from clean
to analogue BBD and "Alien"), with "insanity" and randomise controls. JUCE 6.1 (the LV2 porting project's fork),
CMake, chowdsp_utils, foleys_gui_magic. Built here: LV2 (/usr/lib/lv2/ChowMatrix.lv2, URI
https://github.com/Chowdhury-DSP/ChowMatrix), VST3 (/usr/lib/vst3/ChowMatrix.vst3) and the standalone program
/usr/bin/ChowMatrix with a desktop entry the recipe adds. ChowMatrix has no CLAP build.

## Source

v1.3.0 (2021-12-21) is the latest release. Its GitHub assets are installers, so the tag's archive is used, with
every git submodule at the commit the tag records, each a `source` entry with its sha256: JUCE f7eb3b46 (the LV2
porting project's fork, JUCE 6.1.2 with an LV2 wrapper), chowdsp_utils c34df553, foleys_gui_magic 3f0188ff
(Chowdhury's fork). polylogarithm (Li2) is in the tree. Nothing is downloaded at build time.

## Build choices

- **musl/libc++ (JUCE 6.1.2 fork)**: the changes the proteus (JUCE 7) and vitalium (JUCE 6) recipes make:
  `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of
  glibc-only nl_langinfo keys, the unused AudioPluginInstance template constructor that clang 19+ rejects removed,
  `-include type_traits` (std::alignment_of in juce_AudioSampleBuffer.h). Each sed is followed by a grep.
- **Update check off**: upstream builds with CHOWDSP_AUTO_UPDATE=1: when the editor opens, the plugin asks
  api.github.com for the latest release and shows an "update available" screen that links to upstream's download
  page. Packages are updated by apk and nothing is sent without the user asking: CHOWDSP_AUTO_UPDATE=0 (upstream's
  own switch, one sed + grep). **Maintainer's call**: drop that sed to keep it.
- The fork's LV2 build writes the .ttl files after linking by running its lv2_ttl_generator on the plugin (no
  display needed); it needs the system's LV2 headers at their old lv2plug.in paths, which lv2-devel installs.
- OpenGL: upstream links juce_opengl on Linux (FOLEYS_ENABLE_OPEN_GL_CONTEXT), hence libglvnd-devel; libGL is
  linked, so the library scan finds it.
- No CPU flags upstream.
- **Tests**: BUILD_HEADLESS=ON builds the headless program (build/ChowMatrix, not installed), and `check` runs its
  JUCE unit tests as upstream's CI does (`--unit-tests --all` there) except "Performance Test" and "Save/Load Speed
  Test", which compare wall-clock times against fixed limits: a busy build machine is not a test of the plugin.
- No install rules upstream: the recipe copies the LV2 bundle, VST3 bundle and the standalone, and installs the PDF
  manual. Icon: res/logo.svg as hicolor/scalable/apps/chow-matrix.svg.

## Default audio (standalone)

JUCE's StandaloneFilterWindow. JUCE 6.1 lists the ALSA device type first (ALSA, then JACK; upstream sets JUCE_JACK=1)
and ALSA's "default" device first (juce_linux_ALSA.cpp), i.e. PipeWire's default source and sink; JACK (PipeWire's
libjack, pipewire-libs) is the other choice in the settings. As an effect with an input, JUCE starts with the input
muted ("Mute audio input", against feedback through speakers): the user unticks it once. No change. Not tested on a
running system.

## Licences

ChowMatrix: BSD-3-Clause (LICENSE). chowdsp_utils at this commit: GPL-3.0 (LICENSE; its WDF omega functions are
Stefano D'Angelo's, MIT). JUCE 6.1 under its open-source option, GPL-3.0 (juce_core, juce_events, juce_audio_basics
and juce_audio_devices ISC), with the VST3 SDK (GPL-3.0 option), zlib (Zlib), libpng (Libpng), jpeglib (IJG), FLAC
and Ogg Vorbis (BSD-3-Clause). polylogarithm (Alexander Voigt's Li2, in modules/polylogarithm): LGPL-3.0, stated in
its source files (no licence file in the tree). The binaries as distributed are under GPL-3.0.

**foleys_gui_magic** at this commit carries Foleys' old "dual licence" (BSD-3-Clause "for non commercial projects",
a paid licence "to use this project in paid products"); Foleys relicensed the project to plain BSD-3-Clause on
2023-07-27 (commit 4f83f1e0), copyright "2019-2023". Written on the reading that the BSD-3-Clause terms apply
(ChowMatrix is free software, FenrirOS is no paid product); **maintainer's call**. The chow-tape-model NOTES.md has
the details. Licence files are in /usr/share/licenses/chow-matrix/.

## Add-on

files/org.fenriros.plugins.ChowMatrix.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm. The desktop file (chow-matrix.desktop)
has Keywords=delay;echo;feedback;multi-tap;diffusion;pitch shift;effect;ChowDSP;.

## History (newest first)

- 1.3.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the BSD-3-Clause reading of foleys_gui_magic is fine.
