# neural-amp-modeler-lv2

Mike Oliphant's LV2 port of Neural Amp Modeler: plays .nam captures (WaveNet and LSTM, NAM A1 and A2) of guitar amps
and pedals, and AIDA-X/RTNeural .json models, through his NeuralAudio engine. One mono LV2 plugin
(/usr/lib/lv2/neural_amp_modeler.lv2) with input/output level and a model file parameter (patch:Parameter: hosts
such as Ardour and Carla show a file chooser); no custom UI (brummer10's neural-amp-modeler-ui has no licence,
docs/audio-plugins.md). The bundle also carries its MOD UI (modgui), which desktop hosts ignore. No models are
shipped: ToneHunt/tone3000 captures carry no redistribution grant.

## Source

v0.2.5 (2026-12-20) is the newest release; the GitHub release has only binaries, so the tag's archive is used, with
its submodules as separate `source` entries at the commits recorded (no releases of these are involved; they are the
tag's pinned commits):

- deps/NeuralAudio 5ccca52f (2026-12-18), and its own submodules: NeuralAmpModelerCore 6c22f3f4 (Mike Oliphant's
  fork), RTNeural 5909c449 (his fork), math_approx f6d55e70, AudioDsp 48cf7928 (with pffft 1.3.2 copied in).
- Not fetched: NeuralAudio's deps/eigen (a fork at Eigen's 5.0 branch, the commit "Add 5.0.1 release notes",
  i.e. Eigen 5.0.1) → the system's eigen 5.0.1; NeuralAudio's own deps/json (nlohmann 3.12.0, a file in its
  repository) → the system's nlohmann-json 3.12.0 (both become links to /usr/include/...); deps/lv2 (an LV2 git
  submodule) → the system's LV2 headers; Utils/deps/argparse (only NeuralAudio's command-line utilities, which are
  not built); deps/denormal is a file in the tag.

## Build choices

- CMake, Release. No CPU flags: USE_NATIVE_ARCH (which would add -march=x86-64-v3) is off by default upstream;
  RTNeural's RTNEURAL_USE_AVX is off; AudioDsp's AVX2 library is built only for its own C API, which is off when
  AudioDsp is included by another project. DISABLE_DENORMALS (default on) sets the SSE FTZ/DAZ bits, baseline x86-64.
- NeuralAudio also builds its C API library (libNeuralAudioCAPI.so) in the build tree; it is not installed
  (upstream's install rule installs only the LV2 bundle).
- The plugin is linked with LTO (INTERPROCEDURAL_OPTIMIZATION); the toolchain file's llvm-ar handles the archives.

Checked on 2027-01-02 on this machine (clang, libc++, musl) with headers extracted from the repository's packages
(eigen-devel 5.0.1, nlohmann-json-devel 3.12.0, lv2): NeuralAudio's NeuralModel.cpp and RTNeuralLoader.cpp and
NeuralAmpModelerCore's get_dsp.cpp compile (-fsyntax-only) with the system Eigen and json; the plugin's own sources
were not checked (time).

## Licences

The plugin: GPL-3.0 (LICENCE.md, no "or later" in the sources: GPL-3.0-only). Compiled in: NeuralAudio MIT,
NeuralAmpModelerCore MIT, RTNeural BSD-3-Clause, math_approx BSD-3-Clause, AudioDsp MIT (its pitch shifter derived
from TONE3000's MIT code, THIRD-PARTY-NOTICES.txt), pffft (FFTPACK/NCAR licence, a BSD-style licence with no SPDX
identifier: LicenseRef-pffft, text installed), deps/denormal/architecture.hpp (from Aether, MIT). Eigen (MPL-2.0) and
nlohmann/json (MIT) come from the system. Licence files installed.

## Add-on

files/org.fenriros.lv2.NeuralAmpModeler.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm. Audio is routed by the host; there is no
standalone program.

## History (newest first)

- 0.2.5 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
