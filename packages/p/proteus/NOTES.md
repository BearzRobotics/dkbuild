# proteus

GuitarML's Proteus: plays neural "captures" of guitar amps and pedals (LSTM models trained with
Automated-GuitarAmpModelling, .json files; a model may follow a gain or drive knob), with an input/output gain, a
4-band EQ and a built-in cabinet impulse response. JUCE 7, CMake, RTNeural (xsimd backend). Built here: LV2
(/usr/lib/lv2/Proteus.lv2), VST3 (/usr/lib/vst3/Proteus.vst3) and the standalone program /usr/bin/Proteus (with a
desktop entry the recipe adds). Upstream unmaintained since 2023. The models: the guitarml-tonelibrary package
(/usr/share/guitarml/ToneLibrary/Proteus); Proteus asks for a folder ("Load Tone Folder"; it starts on the Desktop),
so the user picks that directory once.

## Source

v1.2 (2023-01-05) is the only release; its GitHub assets are installers, so the tag's archive is used, with the
submodules at the commits v1.2 records, each a `source` entry: JUCE 4c43bf42 (develop, two commits after its tag
7.0.1, 2022-07-13), RTNeural 0ffc489f (2022-07-29) with its own submodule xsimd dbba514a (xsimd's release 8.0.5),
chowdsp_utils 50563b5a (2022-04-09). Two submodules are the system's instead:

- modules/json (nlohmann/json at a 2022 development commit) → nlohmann-json 3.12.0: `add_subdirectory(json)` becomes
  `find_package(nlohmann_json 3 REQUIRED)` (same target name); RTNeural's own copy becomes a link to
  /usr/include/nlohmann.
- modules/libsamplerate (an unreleased 2022 commit) → libsamplerate 0.2.2 through pkg-config, as an alias target
  named `samplerate` (what the plugin links; chowdsp_dsp's resamplers use it with CHOWDSP_USE_LIBSAMPLERATE=1). The
  version message read from the submodule is removed.

xsimd is pinned rather than the system's 14.3: this RTNeural calls `xsimd::hadd`, which xsimd removed in later
majors (reduce_add); xsimd is header-only and compiled in.

## Build choices

- **musl/libc++ (JUCE 7.0.1+)**: the same changes the vaporizer2 (JUCE 7.0.9) and vitalium (JUCE 6) recipes make, at
  this JUCE's file names: `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the
  language from $LANG instead of glibc-only nl_langinfo keys, the unused AudioPluginInstance template constructor
  that clang 19+ rejects removed, and `-include type_traits` (std::alignment_of in juce_AudioSampleBuffer.h).
  Checked on 2027-01-02 on this machine (clang, libc++, musl, headers extracted from the repository's packages):
  after the seds juce_core, juce_events, juce_data_structures, juce_audio_basics, juce_dsp, juce_audio_formats,
  juce_audio_devices (ALSA, JACK), juce_graphics, juce_gui_basics and juce_audio_processors compile
  (-fsyntax-only); juce_audio_basics and juce_dsp fail without `-include type_traits`. chowdsp_dsp and
  chowdsp_plugin_utils compile against this JUCE; RTNeural and src/RTNeuralLSTM.cpp compile with xsimd 8.0.5 and
  the system json. Not checked: the plugin client wrappers (LV2, VST3, Standalone), the generated JuceHeader and
  Proteus's other sources, LTO linking.
- **CPU**: no flags. Upstream forces RTNeural's xsimd backend, which picks SSE2 from the compiler's target (plain
  -march=x86-64); RTNeural's AVX option is off; JUCE's recommended flags add none.
- **-fno-aligned-allocation** (upstream's warning_flags for clang): over-aligned `new` falls back to plain
  allocation. musl's malloc aligns to 16 bytes, which is what SSE2 xsimd batches need; left as upstream.
- **LTO**: upstream links `juce_recommended_lto_flags`; left as upstream (as vaporizer2).
- No install rules upstream (its .deb script copies the LV2 and VST3 artefacts): the recipe copies them and the
  standalone. Icon: resources/logo.png (256x256) as hicolor/256x256/apps/proteus.png.
- AU (macOS) and AAX (Avid's SDK, not present) are not built; JUCE's VST2 is not in upstream's format list.

## Default audio (standalone)

JUCE's StandaloneFilterWindow: JUCE 7 lists the ALSA device type first and ALSA's "default" device first
(juce_linux_ALSA.cpp), i.e. PipeWire's default source and sink; JACK (PipeWire's libjack) is the other choice in its
settings. Because Proteus is an effect with an input, JUCE starts with the input muted ("Audio input is muted to
avoid feedback loop", shouldMuteInput defaults to true); the user unticks it in the window. So: default output out of
the box, input after one click. No change. Not tested on a running system.

## Licences

Proteus: GPL-3.0 (LICENSE.txt; no "or later" in the sources: GPL-3.0-only). JUCE 7: GPL-3.0 (its open-source option),
with the bundled VST3 SDK (GPL-3.0 option of Steinberg's dual licence), LV2 SDK (ISC), zlib (Zlib), libpng (Libpng),
jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause). RTNeural BSD-3-Clause; xsimd BSD-3-Clause; chowdsp_utils GPL-3.0;
nlohmann/json (MIT) and libsamplerate (BSD-2-Clause) are the system's. The default IR (resources/default_ir.wav) is in
the GPL-3.0 repository. Licence files installed.

## Add-on

files/org.fenriros.plugins.Proteus.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm. The app's desktop file
(proteus.desktop) has Keywords=guitar;amp;amplifier;pedal;distortion;overdrive;neural;GuitarML;.

## History (newest first)

- 1.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
