# vamp-plugin-crepe

IRCAM's Crepe Vamp plugin (Pierre Guillot): the CREPE monophonic pitch tracker (Jong Wook Kim, Justin Salamon, Peter
Li, Juan Pablo Bello, 2018), a convolutional neural network that reads the waveform directly. Outputs: pitch (Hz)
and confidence per 10 ms frame; five model sizes (tiny to full; medium is the default). Among the most accurate
pitch trackers for singing and solo instruments, and robust to noise; slower than pYIN. In Sonic Visualiser or
Partiels: a pitch curve over the spectrogram.

## Source

Tag 4.2.0 (2026-11-24), the latest release. Submodules at the commits the tag records: ircam-vamp-extension
7c6b44bd, vamp-plugin-packager 40707536 (MIT; the CMake functions that make the plugin target), tensorflow a481b102.

## Models

The five CREPE models as TensorFlow Lite files, the ones the plugin's CMake downloads: assets of the plugin
repository's "0.0.0" GitHub release ("TensorFlow-Lite Models", marked pre-release: a file container, not a plugin
release), made by resource/create-tflite-models.py from the crepe Python package's Keras weights. 172 MB in all
(tiny 2 MB, small 7, medium 24, large 51, full 89). MIT (crepe's LICENSE, resource/crepe-LICENSE.txt, installed as
crepe.txt). They are sources of this recipe, linked into build/models before configuring (CMake downloads them
only when the five are not there), and installed in /usr/share/vamp-plugin-crepe/models.

## TensorFlow Lite, built in

The plugin links TensorFlow Lite statically, built from the tag's `tensorflow` submodule: a481b102, the v2.21.0
release tag. TensorFlow Lite's CMake fetches its dependencies while configuring (OverridableFetchContent, a thin
wrapper over FetchContent) and XNNPACK's CMake fetches three more; each is a source of this recipe at the commit
TensorFlow 2.21.0 pins, and CMake is pointed at it:

| dependency | pin | licence | how CMake is told |
|---|---|---|---|
| abseil-cpp | d38452e1 | Apache-2.0 | FETCHCONTENT_SOURCE_DIR_ABSEIL-CPP |
| eigen | dcbaf2d6 (GitLab) | MPL-2.0 (EIGEN_MPL2_ONLY) | FETCHCONTENT_SOURCE_DIR_EIGEN |
| farmhash | 0d859a81 | MIT | FETCHCONTENT_SOURCE_DIR_FARMHASH |
| fft2d (Ooura, petewarden/OouraFFT v1.0) | TensorFlow's mirror URL and sha256 | Ooura's terms | FETCHCONTENT_SOURCE_DIR_FFT2D |
| flatbuffers | v25.9.23 | Apache-2.0 | FETCHCONTENT_SOURCE_DIR_FLATBUFFERS |
| gemmlowp | 16e8662c | Apache-2.0 | FETCHCONTENT_SOURCE_DIR_GEMMLOWP |
| ml_dtypes | 00d98cd9 | Apache-2.0 | FETCHCONTENT_SOURCE_DIR_ML_DTYPES |
| ARM_NEON_2_x86_SSE | a15b489e, TensorFlow's mirror URL and sha256 | BSD-style (Intel) | FETCHCONTENT_SOURCE_DIR_NEON2SSE |
| ruy | 3286a34c | Apache-2.0 | FETCHCONTENT_SOURCE_DIR_RUY |
| XNNPACK | 25b42dfd | BSD-3-Clause | FETCHCONTENT_SOURCE_DIR_XNNPACK |
| cpuinfo | 8a921006 | BSD-2-Clause | FETCHCONTENT_SOURCE_DIR_CPUINFO |
| pthreadpool | 0e6ca137 | BSD-2-Clause | PTHREADPOOL_SOURCE_DIR |
| FXdiv | b408327a | MIT | FXDIV_SOURCE_DIR |
| FP16 | 0a92994d | MIT | FP16_SOURCE_DIR |

GitHub's tar.gz archives of the commits XNNPACK's and TensorFlow's Download*.cmake name as .zip (same trees).
FETCHCONTENT_FULLY_DISCONNECTED makes a missing one an error rather than a download. KleidiAI is Arm-only and
switched off by XNNPACK on x86-64. `CMAKE_POLICY_VERSION_MINIMUM=3.5`: ARM_NEON_2_x86_SSE's CMakeLists asks for 3.0,
which CMake 4 refuses.

Why not a tensorflow-lite package: TensorFlow Lite's install rule (TFLITE_ENABLE_INSTALL) needs every one of the
dependencies above as a system package with CMake config files; none but abseil-cpp and eigen is in the tree, and
those at other versions. Both TFLite plugins (vamp-plugin-crepe, vamp-plugin-basic-pitch) carry the same source
list, as upstream does.

One source edit in TensorFlow: tensorflow/lite/CMakeLists.txt adds the profiling and benchmark protos, TensorFlow's
example protos and the benchmark_model tool, all of which need Protocol Buffers, and its FindProtobuf.cmake always
fetches protobuf. The library uses none of them (none of its sources includes their generated headers), so the four
add_subdirectory lines are deleted; without that, configuring stops offline ("Required license file not found for
protobuf", then "benchmark_model links to protobuf::libprotobuf").

CPU: nothing is built with -march; XNNPACK and ruy build their AVX, AVX2, AVX-512 (and newer) kernels per file and
choose one at run time with cpuinfo. Eigen and the rest are built for the x86-64 baseline.

## Vamp SDK and IVE

IVE (ircam-vamp-extension 7c6b44bd, MIT) compiles the Vamp SDK's plugin sources from VAMP_SDK_PATH, or clones the
SDK at d7ceb7d1 and applies its patch. Here: the SDK's 2.10 release tarball (the tree's vamp-plugin-sdk source);
GitHub's compare of v2.10 and d7ceb7d1 changes no file under src/vamp-sdk, vamp-sdk/ or vamp/, and IVE's patch
touches only host SDK headers (the host library is not built).

## Layout

The plugin finds its models in Resources/models of its Vamp bundle (`name.vamp/Contents/x86_64-linux/name.so`,
found with dladdr two directories up). Only hosts built on IRCAM's Vamp SDK fork (Partiels) look inside such
bundles; the standard SDK (Sonic Visualiser, Audacity 3, sonic-annotator, vamp-simple-host) loads libraries lying
directly in a Vamp directory. So the library is /usr/lib/vamp/ircamcrepe.so (with its .cat), which every host finds, and
a sed points the models' folder at /usr/share/vamp-plugin-crepe/models. A symbolic link into a bundle would not do: dladdr gives
the link's path, not its target.

## Build

CMake (C++20, upstream's forced LTO), `jobs:12` (TensorFlow Lite and XNNPACK are a few thousand files). Off:
CVP_TESTER_ENABLE (the test downloads a prebuilt, glibc vamp-plugin-tester while configuring), CVP_ENABLE_DEBUG (a
scheme that opens Partiels), sccache. The build collects the licence files of everything inside into the bundle's
Resources/licenses (with ThirdPartyNotices.txt); they are installed from there. The packager's zip target writes
package/ in the source tree; unused.

Checked on the workstation (musl, clang 23, libc++, CMake 4.5): with the sources above, the recipe's TensorFlow sed
and these options, CMake configures the crepe plugin 4.2.0 with no download. In 15 minutes at -j2 (then stopped),
about 480 objects compiled without an error: flatc, cpuinfo, pthreadpool and 415 of XNNPACK's kernels, AVX-512 ones
included. TensorFlow Lite itself, the plugin and the link were not reached.

## Default audio

None: an analysis plugin, no audio device.

## Hosts

AppStream add-on extends `sonic-visualiser`, `org.audacityteam.Audacity3` (the pitch output has one bin, so Audacity 3 lists it) and `Partiels`. Not `tony`.

## Licences

MIT: the plugin, IVE, the packager, the CREPE models, farmhash, FP16, FXdiv, the Vamp SDK (MIT-style, with KissFFT,
BSD-3-Clause). Apache-2.0: TensorFlow, Abseil, FlatBuffers, gemmlowp, ruy, ml_dtypes. MPL-2.0: Eigen (MPL2-only
parts). BSD-3-Clause: XNNPACK; BSD-2-Clause: cpuinfo, pthreadpool; BSD-style: ARM_NEON_2_x86_SSE; Ooura's terms: fft2d
(LicenseRef-Ooura-FFT). Every file is installed from the bundle's Resources/licenses.

## History (newest first)

- 4.2.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
