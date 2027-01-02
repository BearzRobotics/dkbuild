# noise-suppression-for-voice

werman's Noise Suppression for Voice (GPL-3.0-or-later): Xiph's RNNoise (a recurrent neural network trained on
speech) as real-time plugins that remove background noise (fans, keyboards, traffic, hum) from a voice. It is the
plugin most Linux guides use for a microphone: PipeWire's filter-chain loads its LADSPA build. Built here:

- LADSPA `/usr/lib/ladspa/librnnoise_ladspa.so` (labels `noise_suppressor_mono`, `noise_suppressor_stereo`)
- LV2 `/usr/lib/lv2/rnnoise_mono.lv2`, `rnnoise_stereo.lv2` (URIs `https://github.com/werman/noise-suppression-for-voice#mono`, `#stereo`)
- VST3 `/usr/lib/vst3/rnnoise.vst3`
- VST2 `/usr/lib/lxvst/rnnoise_mono.so`, `rnnoise_stereo.so`, built from FST (GPL-3.0-or-later reverse-engineered
  VST2 headers in the tree), not Steinberg's withdrawn SDK
- `/usr/bin/noise-suppressor-setup`: upstream's terminal tool (Python, standard library only) that writes a PipeWire
  filter-chain config for the LADSPA plugin and can record an echo test.

## Source

Tag v1.22 (2026-10-25, the latest release; v1.21 was a pre-release). The tag archive has everything in external/:
JUCE 7.0.12, FST, RNNoise (Xiph's, with its model weights compiled in from rnnoise_data.c, 29 MB of C) and
Catch2's header (tests only). No submodules, nothing downloaded at build time. The system's rnnoise package (0.2) is
not used: upstream carries a newer RNNoise (with the x86 RTCD kernels) and its CMake has no switch for a system copy.

## Build choices

- `BUILD_FOR_RELEASE=ON` as upstream's release CI: LTO and `BUILD_RTCD=ON` (stated explicitly too). RTCD is
  RNNoise's run-time CPU detection: nnet_avx2.c and nnet_sse4_1.c are compiled with `-mavx -mfma -mavx2` /
  `-msse4.1` and called only when cpuid says the CPU has them; everything else is plain -march=x86-64.
- `BUILD_VERSION=1.22` (upstream's release CI passes the tag; otherwise the plugins report 1.99, the project()
  version).
- AU/AUv3 OFF (macOS only). Tests ON: Catch2 tests of the RNNoise wrapper, run in `check`.
- libatomic: `RnNoiseCommonPlugin` holds a 12-byte struct in `std::atomic`, which clang compiles to
  `__atomic_load`/`__atomic_store` library calls; upstream links `atomic` for clang. Kept, with
  libatomic-chimera-devel (this system's libatomic) as a build dependency. Checked on the host: a 12-byte
  `std::atomic` does not link without it.

## Source changes (musl / libc++), all seds in setup with a test after each

JUCE 7.0.12 (files with CRLF ends), the same changes as the vaporizer2 recipe makes to JUCE 7.0.9 and JUCE 8 makes
itself:
- `<execinfo.h>`: included only where it exists; getStackBacktrace() says "no stack trace on this system".
- `struct stat64` only with glibc (musl's stat is 64-bit).
- getUserLanguage()/getUserRegion(): JUCE's BSD branch without glibc (no `_NL_ADDRESS_*` in musl).
- AudioPluginInstance's unused `short[][2]` template constructor removed (clang 19+ rejects it).
- `-include type_traits` in CXXFLAGS (std::alignment_of_v in juce_AudioSampleBuffer.h).

Catch2 (tests only): `#include <new>` added (std::nothrow; libc++ does not bring <new> in through <string>).

Checked on the host (musl, clang, libc++, -march=x86-64): after the seds, juce_core.cpp, juce_audio_basics.cpp, the
common plugin code, the LADSPA plugin and the tests pass `clang++ -fsyntax-only`. The GUI modules could not be
checked (no X11 or freetype headers on the host).

## Using it (nothing is set up by the package)

The package is inert: it installs plugins and a tool, and changes no PipeWire configuration.

- **A denoised microphone for every program**: run `noise-suppressor-setup` in a terminal, choose the microphone and
  the settings, try the echo test, and apply. It writes `~/.config/pipewire/pipewire.conf.d/99-noise-suppressor.conf`
  (a filter-chain source "Noise Canceling source"). The tool restarts PipeWire with `systemctl --user`; FenrirOS has no
  systemd, so the tool says so and the user logs out and in (or restarts the pipewire user service with dinit) to load
  it. The same config can be written by hand from README.md ("Manual setup").
- **EasyEffects**: its own "Noise Reduction" effect is RNNoise too, built into EasyEffects from the rnnoise library;
  EasyEffects does not load this plugin (it has no general LADSPA/LV2 host, only the effects it knows by URI). Use
  EasyEffects' effect for EasyEffects; use this plugin for a PipeWire filter-chain source (above), or in a DAW.
  Running both on the same microphone denoises twice.
- **DAWs and editors**: Ardour, Carla, LMMS (through Carla), Gjallar, Audacity 4 (LV2/VST3) and Audacity 3 (LADSPA,
  LV2) list it as "RNNoise suppression for voice" / "Noise Suppressor for Voice".
- Settings: VAD Threshold (default 85 %: blocks the network thinks are not voice are silenced), VAD Grace Period,
  Retroactive VAD Grace (adds latency), Mix / Dry Mix. Fixed latency 30 ms (reported to LV2/VST hosts; LADSPA has a
  `latency` output port).

## AppStream add-on (files/org.fenriros.plugins.NoiseSuppressionForVoice.metainfo.xml)

Extends `ardour9`, `carla`, `lmms`, `org.zrythm.Zrythm` (Gjallar), `org.audacityteam.Audacity` (Audacity 4: LV2/VST3)
and `org.audacityteam.Audacity3` (LADSPA/LV2). Keywords: voice, vocals, microphone, noise, denoise, noise suppression,
noise reduction, rnnoise, singing, podcast, pipewire.

## Licences

- The plugins and the setup tool: GPL-3.0-or-later (LICENSE, file headers).
- RNNoise: BSD-3-Clause (external/rnnoise/COPYING). FST: GPL-3.0-or-later. ladspa.h: LGPL-2.1-or-later.
- JUCE 7.0.12: GPL-3.0 (its open-source option); JUCE's VST3 SDK: GPL-3.0 (its open-source option); code JUCE
  compiles in for these modules: zlib (Zlib), libpng (Libpng), libjpeg (IJG).
- Catch2 (BSL-1.0) is used by the tests only and not installed.
- Licence files are in /usr/share/licenses/noise-suppression-for-voice/.

## History (newest first)

- 1.22 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
