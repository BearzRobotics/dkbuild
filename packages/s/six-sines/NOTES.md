# six-sines

Six Sines (Paul Walker, "baconpaul"): a small synthesizer of six sine operators that modulate each other at audio
rate (phase, ring/amplitude and frequency modulation), with a modulation matrix, macros, MPE, microtuning (MTS-ESP)
and factory patches. A CLAP-first plugin: the synth is a CLAP plugin, and clap-wrapper makes the VST3 and the
standalone program from it; the editor uses JUCE 8 through sst-jucegui. Built here: the standalone program
(/usr/bin/Six Sines), the CLAP plugin (/usr/lib/clap/Six Sines.clap) and the VST3 plugin
(/usr/lib/vst3/Six Sines.vst3). Each plugin file holds two plugins, "Six Sines" and "Six Sines, Seven Outs" (the
operators on separate outputs).

## Source

Release v1.2.1 (2026-07-20, the latest; not the rolling "Nightly", which is 1.3.0 development). The release asset
six-sines-source-18ecb36.tar.gz is the git tree with its submodules (JUCE 8.0.10, clap, clap-helpers, clap-wrapper,
sst-basic-blocks, sst-clap-helpers, sst-cpputils, sst-filters, sst-jucegui, sst-plugininfra, sst-voicemanager,
SIMDe, fmt, libsamplerate, MTS-ESP client, Catch2 2.13.9); its md5 matches upstream's artifact_md5sum.txt (upstream
publishes no sha256 for this release). No top directory: $srcdir is /build.

**What clap-wrapper would download.** libs/CMakeLists.txt sets CLAP_WRAPPER_DOWNLOAD_DEPENDENCIES, so clap-wrapper's
cmake/base_sdks.cmake fetches with CPM, at configure time: the VST3 SDK (v3.8.0_build_66, with its submodules base,
public.sdk, pluginterfaces and cmake), RtAudio 6.0.1 and RtMidi 6.0.0 (the standalone's audio and MIDI). The recipe
takes the same versions as sources (the VST3 SDK's submodules at the commits the v3.8.0_build_66 tag records:
base 3d2e82f, pluginterfaces 31d6eeb, public.sdk a3911a4; cmake/ is left out, as only the vst3_validator target,
not built, uses it) and passes `-DCLAP_WRAPPER_DOWNLOAD_DEPENDENCIES=FALSE` with VST3_SDK_ROOT, RTAUDIO_SDK_ROOT and
RTMIDI_SDK_ROOT, clap-wrapper's own variables for that ("is FOO_SDK_ROOT set? If so assume it is correct").
clap-wrapper then adds RtAudio and RtMidi with add_subdirectory and links them statically, as upstream's builds do.
The tree's rtaudio (6.0.1) and rtmidi (6.1.0) packages are not used: clap-wrapper builds them from source
directories and links their CMake targets; using the system libraries would mean changing clap-wrapper's CMake.

## Build choices

- **CPU** (sed + test): upstream's cmake/compile-options.cmake compiles everything with `-march=nehalem` (SSE4.2)
  on x86. The line goes; the x86-64 baseline is plain -march=x86-64. Without it, the one instruction above SSE2 that
  the code uses is the sine table's horizontal add (`SIMD_MM(hadd_ps)`, SSE3, twice in src/dsp/sintable.h): it
  becomes SIMDe's `simde_mm_hadd_ps` (sed + test), the same operation, native where SSE3 is enabled and SSE2
  shuffles otherwise. Checked 2027-01-02 with `clang++ -std=c++20 -O1 -march=x86-64 -c` on src/synth/voice.cpp
  (fails before the sed: "_mm_hadd_ps requires target feature 'sse3'"; compiles after), and on synth.cpp, patch.cpp,
  mod_matrix.cpp, sintable.cpp and clap/six-sines-clap.cpp. sst-filters' FastTiltNoiseFilter in this version
  has no SSE4.1 requirement (unlike surge-xt's).
- **musl in JUCE 8.0.10** (four seds with greps, as the ultramaster-kr106, noise-suppression-for-voice and proteus
  recipes): <execinfo.h> only where it exists, plain `stat` instead of `stat64` without glibc, JUCE's BSD branch for
  the user's language/region. JUCE 8.0.15 has these itself.
- **JUCE 8.0.10 and clang 19+** (sed + test): AudioPluginInstance's unused template constructor from a short[][2]
  array calls an AudioProcessor constructor that does not exist, which clang rejects; removed (JUCE 8.0.12 removed
  it). Checked: juce_core.cpp and the juce_audio_processors headers compile with `clang++ -fsyntax-only
  -march=x86-64` after the JUCE seds and fail before them.
- **VST3 SDK and libc++** (sed + grep): public.sdk/source/common/threadchecker_linux.cpp calls std::terminate
  without <exception>. Checked: every file clap-wrapper compiles from the SDK passes `clang++ -std=c++20
  -fsyntax-only` after the sed (funknown.cpp's <stdatomic.h> path, taken with libc++, compiles as it is).
- **Catch2 and libc++** (sed + grep): std::nothrow without <new>, as in the ob-xf recipe.
- COPY_AFTER_BUILD=FALSE (upstream's option, default TRUE: copies into the builder's ~/.clap and ~/.vst3).
- **Tests**: six-sines-test (Catch2) is EXCLUDE_FROM_ALL upstream; the build step builds it and check runs it, as
  upstream's CI does (headless). six-sines-perf (benchmarks) is not built.
- **Formats**: CLAP, VST3 and the standalone, as upstream's Linux release. No LV2 (clap-wrapper has no LV2
  wrapper) and no AU (macOS).
- The version (About screen) comes from the archive's BUILD_VERSION (v1.2.1, 18ecb36).

## Default audio (standalone)

clap-wrapper's standalone plays through RtAudio, opened with RtAudio::Api::UNSPECIFIED, which takes the first
compiled API that has devices, in RtAudio's order ALSA, JACK, PulseAudio (rtaudio_compiled_apis). RtAudio's ALSA
probe lists the "default" device first when `snd_ctl_open("default")` works (PipeWire's ALSA configuration defines
ctl.!default as well as pcm.!default) and makes it the default output and input; the standalone starts on
getDefaultOutputDevice(). So Six Sines plays to the desktop's default output through PipeWire without any change,
and it needs no audio input. RtAudio's JACK and PulseAudio APIs are built too (pipewire-devel's jack.pc,
libpulse-devel) and can be chosen in the standalone's settings. Read from RtAudio 6.0.1's source; not run.

## Desktop entry (files/six-sines.desktop)

Upstream ships none. Written here: Name=Six Sines, GenericName=Synthesizer, Exec="Six Sines", Icon=six-sines
(resources/icon/SixSinesIcon.png, 512×512), Categories=AudioVideo;Audio;Music;Midi;, Keywords with FM, phase
modulation, operators.

## AppStream add-on (files/org.fenriros.plugins.SixSines.metainfo.xml)

Extends `ardour9` (VST3), `carla` (VST3, CLAP), `lmms` (Carla Rack/Patchbay), `org.zrythm.Zrythm` (Gjallar: VST3,
CLAP) and `org.rncbc.qtractor` (VST3, CLAP). Not Audacity (an instrument).

## Licences

- Six Sines: MIT (LICENSE.md). The binaries link GPL-3.0-or-later code (sst-basic-blocks, sst-filters) and JUCE
  under AGPL-3.0, so the programs as distributed are GPL-3.0/AGPL-3.0; upstream ships resources/LICENSE_GPL3 with
  its releases for that reason. Both are installed.
- sst-clap-helpers, sst-cpputils, sst-jucegui, sst-voicemanager, sst-plugininfra (its tinyxml and strnatcmp: Zlib),
  clap, clap-helpers, clap-wrapper, fmt, SIMDe, RtAudio, RtMidi: MIT. libsamplerate: BSD-2-Clause. MTS-ESP client:
  0BSD. VST3 SDK 3.8: MIT.
- JUCE 8.0.10: AGPL-3.0 (its open-source option). Its bundled code: LV2 SDK (ISC; not built here), HarfBuzz (MIT),
  SheenBidi (Apache-2.0), zlib, libpng, libjpeg, FLAC, Ogg Vorbis.
- Fonts compiled in: Manrope and Anonymous Pro, OFL-1.1 (OFL.txt beside them, installed).
- Factory patches: with the repository (MIT); the README credits Kinsey Dulcet and others for many of them.
- The licence files are installed in /usr/share/licenses/six-sines/.

## History (newest first)

- 1.2.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
