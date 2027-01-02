# vamp-plugin-whisper

IRCAM's Whisper Vamp plugin (Pierre Guillot): speech recognition with OpenAI's Whisper models, run by whisper.cpp,
inside a Vamp host. It writes markers with the recognised text, per phrase, word or token (the "Split Mode"
parameter), each with a confidence; the language is detected unless chosen. In Partiels and Sonic Visualiser the
text appears as a marker layer over the waveform or spectrogram; in Audacity 3 (Analyze > Whisper) as a label track,
which can be exported as subtitles or text.

## Source

Tag 5.1.0 (2026-11-24), the latest release. Submodules at the commits the tag records:
- ircam-vamp-extension 7c6b44bd (IVE, MIT): the plugin adapter with IRCAM's extension (hosts that know IVE, such
  as Partiels, get extra information; other hosts see a plain Vamp plugin).
- vamp-plugin-packager 64e43e40 (MIT): the CMake functions that make the plugin target (vpp_add_plugin).
- whisper.cpp 5eaee0cc: not used (below).

IVE compiles the Vamp SDK's plugin sources (PluginAdapter.cpp, RealTime.cpp, FFT.cpp) from a source tree given as
VAMP_SDK_PATH, or clones the SDK at d7ceb7d1 and applies its patch. Here: the SDK's 2.10 release tarball (the
tree's vamp-plugin-sdk source). GitHub's compare of v2.10 and d7ceb7d1 changes no file under src/vamp-sdk, vamp-sdk/
or vamp/; IVE's patch touches only two host SDK headers, and the host library is not built (IVE_BUILD_HOST_LIBRARY
is off).

## whisper.cpp: the system's

Upstream builds its whisper.cpp submodule into the plugin (static, GGML_NATIVE off). The submodule is 5eaee0cc
(2026-11-20), the commit just before whisper.cpp's v1.9.6 tag, the version packages/w/whisper.cpp builds. A sed
replaces `add_subdirectory(whisper.cpp)` with `pkg_check_modules(... whisper)` and links PkgConfig::WHISPER: the
system's libwhisper.so, whose ggml picks a CPU variant at run time (GGML_CPU_ALL_VARIANTS) and has the Vulkan and
OpenBLAS backends. The submodule build would have been either one CPU level for every file or AVX2 everywhere. The
whisper.cpp licence copy in the bundle's post-build step is removed (the package installs its licences itself).
whisper_context_default_params() keeps use_gpu on: a Vulkan device is used when there is one, the CPU otherwise.

## Models

Upstream's CMake downloads five ggml models at configure time (resource/models.txt) and copies them into the Vamp
bundle (about 1.3 GB). Here each is its own data package, whisper.cpp-model-* (base-q5-1, tiny-q5-1, small-q5-1,
medium-q5-0, large-v3-turbo-q5-0), in /usr/share/whisper.cpp/models; a sed sets WVP_MODEL_CAPACITIES to nothing
so nothing is downloaded. The plugin depends on the base model, its default (index 0 of its "Model" parameter);
installing another model package adds it to the list (they depend on the plugin). The list keeps upstream's order
(base, then models in $WHISPERMODELSPATH, then tiny, small, medium, large-v3-turbo); documents store the index.
No model package existed in the tree: the audacity3-openvino-models-whisper-* packages hold unquantized models and
OpenVINO encoders in /usr/lib/openvino-models, not these five files.

## Layout

The plugin finds its models in Resources/models of its Vamp bundle (`name.vamp/Contents/x86_64-linux/name.so`,
found with dladdr two directories up). Only hosts built on IRCAM's Vamp SDK fork (Partiels) look inside such
bundles; the standard SDK (Sonic Visualiser, Audacity 3, sonic-annotator, vamp-simple-host) loads libraries lying
directly in a Vamp directory. So the library is /usr/lib/vamp/ircamwhisper.so (with its .cat), which every host
finds, and a sed points the models' folder at /usr/share/whisper.cpp/models. A symbolic link into a bundle would
not do: dladdr gives the link's path, not its target.

## Build

CMake (C++20, upstream's forced LTO). Off: WVP_TESTER_ENABLE (the test downloads a prebuilt, glibc
vamp-plugin-tester while configuring), WVP_ENABLE_DEBUG (a scheme that opens Partiels), sccache. The packager's
"Whisper_package" target still zips the bundle into package/ in the source tree; unused. `git log` for the build id
finds no checkout: the id is empty (only the manual shows it).

Checked on the workstation (musl, clang, libc++): CMake configures with the recipe's seds and options (a stand-in
whisper.pc pointing at whisper.cpp 1.9.6's headers), and the IVE and Vamp SDK libraries and wvp.cpp compile. Not
linked or run (no whisper.cpp library on the workstation).

## Default audio

None: an analysis plugin, no audio device.

## Hosts

AppStream add-on extends `sonic-visualiser`, `org.audacityteam.Audacity3` (the output has no bins and carries
labels, so Audacity 3 lists it and writes a label track) and `Partiels`. Not `tony`.

## Licences

MIT (the plugin, IVE, the packager, whisper.cpp and ggml, the models). Inside: the Vamp SDK (MIT-style, with KissFFT,
BSD-3-Clause) and a resampler adapted from JUCE 7's Lagrange interpolator (ISC). resource/ThirdPartyNotices.txt has
every notice; installed with the plugin's, IVE's and the SDK's licence files.

## History (newest first)

- 5.1.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
