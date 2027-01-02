# distrho-ports

DISTRHO-Ports (falkTX / DISTRHO): Linux and LV2 ports of open-source JUCE plugins, built with meson against
DISTRHO's own JUCE forks (JUCE 5 for the old ports, 6.1 and 7 for the newer). Built here: 23 ports as LV2
(`/usr/lib/lv2/NAME.lv2`) and VST2 (`/usr/lib/vst/NAME.so`, JUCE's own VST interface header, no Steinberg SDK), plus
VST3 (`/usr/lib/vst3`) for the JUCE 6.1/7 ports (DISTRHO offers none for the JUCE 5 ports). No standalone programs
(DISTRHO-Ports builds none), so no desktop files and no default-audio question.

| Port (meson name) | Installed as | What | Licence (as found) |
|---|---|---|---|
| drumsynth | drumsynth | juced DrumSynth, drum synthesizer | GPL-2.0-or-later |
| easySSP | EasySSP | Tomatl's spectrum, stereo and peak analyser | GPL-3.0 (upstream repo), dsp-utility BSD-2-Clause |
| eqinox | eqinox | juced EQinox equalizer | GPL-2.0-or-later, LGPL parts |
| HiReSam | HiReSam | Klangfreund's spectrum analyser | GPL-2.0-or-later |
| juce-opl | JuceOPL | OPL2 (AdLib) FM synthesizer, DOSBox's emulator | GPL-2.0-or-later, LGPL-2.1-or-later |
| klangfalter | KlangFalter | convolution reverb | GPL-3.0-or-later |
| LUFSMeter, LUFSMeter-Multi | LUFSMeter, LUFSMeterMulti | EBU R128 / ITU BS.1770 loudness meters | GPL-2.0-only ("Version 2") |
| luftikus, pitchedDelay, refine | Luftikus, PitchedDelay, ReFine | lkjb's analogue-style EQ, pitch-shifting delay, enhancer | MIT (upstream lkjbdsp/lkjb-plugins; no notice in this tree) |
| tal-dub-3, tal-filter, tal-filter-2, tal-reverb, tal-reverb-2, tal-reverb-3, tal-vocoder-2 | TAL-… | TAL's delay, filters, reverbs and vocoder | GPL-2.0-only mostly (TAL's "GPL Version 2"), a few files or-later |
| temper | Temper | Creative Intent's distortion (OpenGL editor) | GPL-3.0 (upstream), LGPL-2.1 parts |
| vex | vex | juced Vex, three-oscillator synthesizer | GPL-2.0-or-later, LGPL parts |
| roth-air | Roth-Air | Daniel Rothmann's "air" presence processor | GPL-3.0 (LICENSE), MIT file headers, DspFilters MIT |
| swankyamp | SwankyAmp | Resonant DSP's tube guitar amp | GPL-3.0-or-later; optional-lite BSL-1.0 |
| syndicate | Syndicate | White Elephant Audio's multi-chain plugin host (hosts LV2/VST3 inside) | GPL-3.0-or-later (with WECore) |

## Source: a git snapshot (opted in)

A git snapshot, not a release: opted in by the maintainer (2027-01-01, all snapshot-only plugins of
docs/audio-plugins.md). DISTRHO-Ports' last release is the tag 2021-03-15 (vitalium and tal-noisemaker are built
from it); master has 88 commits since, the last d3b62da on 2025-09-14: the JUCE forks updated (JUCE 5 fixed for
current FreeType, JUCE 6.1 and JUCE 7 forks added), the ports regrouped by JUCE version (ports-juce5, ports-juce6.0,
ports-juce6.1, ports-juce7), and two new ports, Roth-AIR and Syndicate (SwankyAmp, in the release already, moved to
JUCE 6.1). The inventory lists
"DISTRHO-Ports' post-2021 ports" among the opted-in snapshots; one snapshot gives those and the 2021 ports on the
updated forks, where the release's JUCE 5 copy would need more fixes for today's toolchain. Version
2021.03.15_git20250914 (last release, commit date).

Sources: the archive of d3b62da and its git submodules at the commits it records, DISTRHO/JUCE archives:
libs/juce5/source d1a2d59 (2025-09-14), libs/juce6.1/source 2cf0224 (2023-12-31), libs/juce7/source 3297956
(2025-09-14). libs/juce6.0/source (24b7e3b) is Vitalium's only and is not fetched. Nothing is downloaded at build
time.

## Decisions

- **Ports left out** (-Dplugins lists the rest; meson builds every port by default):
  - dexed, tal-noisemaker, vitalium: packaged on their own (dexed from its own upstream, 1.1.1; tal-noisemaker and
    vitalium from the 2021-03-15 release). Shipping them here too would install the same plugin bundles twice.
  - obxd: 2DaT's OB-Xd, a snapshot-only project superseded by OB-Xf (ob-xf, batch 19 of docs/audio-plugins.md).
    If the maintainer wants the old OB-Xd anyway, adding `obxd` to -Dplugins is the cheapest way.
  - **arctican-function, arctican-pilgrim, drowaudio-distortion, drowaudio-distortionshaper, drowaudio-flanger,
    drowaudio-reverb, drowaudio-tremolo, stereosourceseparation, wolpertinger: no licence stated.** Their files carry
    no licence notice of their own (dRowAudio's say "Copyright 2009 dRowAudio. All rights reserved."; the few GPL
    notices in drowaudio and Wolpertinger are JUCE's project-template headers), there is no LICENSE file, and no
    current upstream with a licence was found (the StereoSourceSeparation author's repository is gone, a search found
    none for Arctican or Wolpertinger, and the drowaudio GitHub repository, MIT, holds the JUCE module and a demo,
    not these plugins). DISTRHO has distributed
    them since 2012 and Arch packages them (licence "GPL2 LGPL3"), so they were presumably released as free
    software, but nothing in hand shows it. **Maintainer's call**: to ship them, add their meson names to -Dplugins,
    their installed names (TheFunction, ThePilgrim, drowaudio-*, StereoSourceSeparation, Wolpertinger) to the install
    checks, and note the decision here.
  - chow (ports-juce6.1/chow) is not in meson's plugin choices upstream, so it is never built.
- **JUCE 6.0 not entered**: libs/meson.build and meson.build enter libs/juce6.0 and ports-juce6.0 whatever the
  selection, and `ninja` would compile that JUCE for nothing. Two seds enter them only when `vitalium` is selected.
  Checked: `meson setup` with the selection below succeeds with libs/juce6.0/source empty (meson checks that every
  source file exists at setup).
- **musl/clang in the JUCE forks** (four changes per fork, each with a check; the same as the vitalium,
  tal-noisemaker, stochas and noise-suppression-for-voice recipes at each fork's line texts): `<execinfo.h>` only
  where it exists; plain `stat` instead of glibc's `stat64`; the glibc-only nl_langinfo language/region keys replaced
  by $LANG; the AudioPluginInstance template constructor clang 19+ rejects removed. CXXFLAGS `-include type_traits`
  (libc++). The JUCE 5 fork already has the FreeType 2.13 type fix that tal-noisemaker's recipe had to add to the
  2021 copy.
- **musl's NULL in juced**: musl's <stddef.h> defines NULL as `nullptr` in C++ (glibc's as `__null`, an integer),
  and juced's OSC code (libs/juced/source/audio/osc, compiled into the juced library that drumsynth, eqinox and vex
  link) writes string terminators as `static_cast<char>(NULL)`, which is ill-formed with nullptr (8 errors in the
  syntax check). A sed writes `'\0'` instead, with checks.
- **CPU flags**: DISTRHO's `optimizations` and `sse-optimizations` (default on) add -ffast-math, -mtune=generic,
  -msse, -msse2, -mfpmath=sse: all in the x86-64 baseline. -fprefetch-loop-arrays is GCC's; clang ignores it.
  LTO is off upstream (lto-optimizations false).
- **VST2**: built (upstream's default) from JUCE's own VST interface header (juce_VSTInterface.h /
  juce_VSTMidiEventList.h in DISTRHO's forks), not Steinberg's SDK; Carla, Ardour and Qtractor load Linux VST2.
- **Syndicate** installs its PluginScanServer program next to each format (scripts/install-syndicate-scanner.sh,
  bash, run by `meson install`); its VST2 goes into /usr/lib/vst/Syndicate.vst/. It writes its configuration and
  scan results under the user's data directory when used.
- The LV2 .ttl files are generated at build time: scripts/generate-lv2.sh (bash; it runs `file` on the plugin to pick
  an emulator) runs libs/lv2-ttl-generator on each built LV2 plugin (it loads the plugin).
- **Tests**: upstream has none (`!check`). test.toml runs TAL-Reverb-2 (JUCE 5) and SwankyAmp (JUCE 6.1) over a sine
  in ffmpeg's lv2 filter and loads Syndicate (JUCE 7, LV2) and Roth-AIR (VST3) with Carla's scanner.

## Checked without a build (2027-01-02)

- The setup script's seds and greps run cleanly on the snapshot with the three fork archives in place.
- `meson setup` (clang, pkg-config pointed at the -devel packages from repo/ unpacked in a scratch directory) with the
  -Dplugins list succeeds; `clang++ -fsyntax-only -march=x86-64` over its compile_commands.json: results in the
  batch report.
- Not checked: code generation, linking, the .ttl generation, running any plugin.

## AppStream add-on (files/org.fenriros.plugins.DISTRHOPorts.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla rack), `org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar: LV2
and VST3) and `org.audacityteam.Audacity` (Audacity 4 loads the LV2/VST3 effects). Keywords include vocoder and voice
(TAL-Vocoder-2), loudness and meter (LUFS Meter), guitar and amp (SwankyAmp).

## Licences (maintainer's attention)

- Per port: see the table above. JUCE 5, 6 and 7 are GPL-3.0 as open source (juce_core ISC); bundled in them zlib
  (Zlib), pnglib (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause); the VST3 SDK in the JUCE 6.1/7 forks is
  dual Steinberg proprietary / GPL-3.0 (taken under GPL-3.0). juced (drumsynth, eqinox, vex) is GPL-2.0-or-later with
  LGPL parts; doc/LGPL.txt is the LGPL 3.
- **GPL-2.0-only code (TAL's ports, LUFS Meter) linked with GPL-3.0 JUCE 5** is, read strictly, an incompatible
  combination: the same situation the maintainer accepted for tal-noisemaker ("ship TAL-NoiseMaker", 2027-01-01).
- lkjb's three ports carry no notice here; lkjb's own repository (lkjbdsp/lkjb-plugins, with Luftikus, PitchedDelay
  and ReFine) is MIT (2019). The MIT text is not in this tree, so it is not installed.
- Installed: GPL 2 (doc/GPL.txt), LGPL 3 (doc/LGPL.txt), GPL 3 (from ports-juce6.1/swankyamp/LICENSE),
  optional-lite's BSL-1.0, easySSP's dsp-utility BSD licence, JUCE 5's pnglib licence, the JUCE 7 fork's VST3 SDK
  licence.

## History (newest first)

- 2021.03.15_git20250914 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the nine ports whose sources state no licence stay out.
