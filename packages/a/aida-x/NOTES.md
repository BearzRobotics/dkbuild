# aida-x

AIDA-X (AIDA DSP, Massimo Pennazio and falkTX): a neural amp model player. It loads AIDA-X models (RTNeural
.json/.aidax, trained with AIDA DSP's notebooks; many on tone3000.com) and a cabinet impulse response, with input/output
gain, a noise gate, a 4-band EQ and a pre-/post-EQ switch. Built with DPF (DISTRHO Plugin Framework) and CMake: LV2
(/usr/lib/lv2/AIDA-X.lv2, OpenGL UI), VST2 (/usr/lib/vst/AIDA-X-vst2.so, DPF's own VST2 header, no Steinberg SDK),
VST3, CLAP and the standalone program /usr/bin/AIDA-X. One default model (a TW40 California clean amp) and one IR (V30
cabinet), both by Deer Ink Studios, are compiled in from files/ in the source.

## Source

1.1.1 (2026-12-19) is the newest release. Its asset AIDA-X-1.1.1-src.tar.xz (18 MB) is the tag with all submodules in
place: DPF (with pugl), dpf-widgets, RTNeural (with its Eigen and json copies), FFTConvolver, r8brain and dr_libs.

## Build choices

- **System Eigen and nlohmann/json**: RTNeural's modules/Eigen (3.4.90, a pre-5.0 development snapshot) and
  modules/json (3.11.1) become links to /usr/include/eigen3 (5.0.1) and /usr/include/nlohmann (3.12.0): RTNeural's
  CMake adds modules/Eigen to the include path and its code includes "../modules/json/json.hpp". NeuralAudio runs
  RTNeural on Eigen 5 upstream (neuralrack, neural-amp-modeler-lv2).
- **CPU flags**: none are added. Upstream sets RTNEURAL_XSIMD off (Eigen backend); RTNeural's RTNEURAL_USE_AVX is off
  by default; DPF's CMake adds no -m flags. pffft (r8brain) and FFTConvolver use SSE when __SSE__ is defined, which
  x86-64 always has. Plain -march=x86-64.
- **libc++**: FFTConvolver/Utilities.h includes <xmmintrin.h> inside its namespace; the same sed as impulseloader.
- **Targets**: upstream's list is au, clap, lv2, vst2, vst3 plus the jack standalone; DPF builds `au` only on macOS.
  DPF's CMake has no install rules, so the recipe copies the bundles from build/bin.
- **rundeps**: DPF's JACK bridge opens libjack.so.0 with dlopen (pipewire-libs gives PipeWire's). The X11/GL
  libraries are linked normally (not dlopen), so the library scan sees them.
- Desktop entry files/aida-x.desktop (upstream ships none for Linux), icon graphics/ax.svg as
  /usr/share/pixmaps/aida-x.svg (a wide logo, not square).

Checked on 2027-01-02 on this machine (clang, libc++, musl) with headers extracted from the repository's packages:
src/aidadsp-plugin.cpp (RTNeural on the system's Eigen and json), src/3rd-party.cpp, r8brain and FFTConvolver compile
(-fsyntax-only) after the setup step, except for the names from the generated Files.cpp/Graphics.cpp, which only the
build makes; DPF's JACK main (DistrhoPluginMain.cpp for the standalone, with the auto-connect patch and
FENRIROS_JACK_AUTOCONNECT=2) compiles. The OpenGL UI was not checked.

## Default audio (standalone)

DPF's standalone is a JACK client (PipeWire's libjack, no jackd needed) that connects no ports. files/
dpf-jack-autoconnect.patch, the stomptuner recipe's patch (applied to modules/dpf in setup), adds after
`jackbridge_activate` an optional connection to the first physical ports found with `jack_get_ports(...,
JackPortIsPhysical | ...)`, never `system:playback_N` names (cf. packages/g/geonkick/NOTES.md). Built with
FENRIROS_JACK_AUTOCONNECT=2: the two outputs go to the first two playback ports (PipeWire lists the default sink's
first; under jackd system:playback_1/2). The input is not connected (outputs only, the maintainer's decision for x42's
JACK programs, 2027-01-01): the user connects a guitar input in qpwgraph or Carla. The standalone's own "enable audio
input" button (DPF's requestAudioInput) asks the host for input; it does not pick a port. Without any JACK server DPF
falls back to RtAudio (ALSA "default", i.e. PipeWire, or PulseAudio). Not tested on a running system.

## Licences

AIDA-X: GPL-3.0-or-later (LICENSE, SPDX headers). Compiled in: DPF, pugl and dpf-widgets ISC; DPF's VST2 header
(xaymar-vst2) BSD-3-Clause; RtAudio/RtMidi MIT; nanovg (DPF) Zlib; Blendish MIT; CLAP headers MIT; RTNeural
BSD-3-Clause; FFTConvolver MIT; r8brain MIT, its pffft.cpp under the FFTPACK/NCAR licence (BSD-style, no SPDX identifier: LicenseRef-pffft; its header comment is installed as pffft.LICENSE); dr_libs Unlicense OR MIT-0. Eigen (MPL-2.0) and nlohmann/json (MIT) come
from the system. The built-in default model and IR (Deer Ink Studios) are in upstream's GPL-3.0-or-later repository
with no separate licence; they are distributed by upstream as part of the program. Licence files installed.

## Add-on

files/org.fenriros.plugins.AIDA-X.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
