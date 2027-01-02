# in-formant

InFormant: real-time voice analysis (C++17, Qt 6 Quick + Qt Charts, OpenGL). It shows a scrolling spectrogram of the
microphone with the pitch (YIN/MPM/RAPT) and formants F1-F4 (LPC: autocorrelation, covariance, Burg; Karma; a
neural "Deep" tracker) drawn over it, a waveform/oscilloscope and a glottal-flow view (IAIF), and has a formant
synthesizer. For a singer: see your pitch and the resonances (vowel, brightness, "ring") while you sing or speak,
live; used a lot for voice training and vowel work.

## Version

- 3.1.2 (2021-07-04) is the newest release. The tags sort confusingly: v1.0-alpha..v1.3 (2020-02) are the old
  "speech-analysis" series and 1.3.1..2.1.6/3.0.x come after them by date; GitHub's "latest release" 3.1.2 is the real
  newest. The default branch (with-qt) is 5 commits past it, all Docker/CI files and a Dockerfile typo. Last push
  2023-09.
- The project is dormant. The same organisation's `re-formant` (C++, ImGui/GLFW, one v0.1-alpha tag, 2025) is a
  rewrite "still relatively early into development", with no licence file and only Windows builds: not packaged.
  The `in-formant-offline` and `libformants` repositories are unreleased experiments.

## Build

- Qt 6 (CMakeLists.txt asks for Qt6 Charts Quick QuickControls2 QuickTemplates2 Qml Widgets OpenGL; the Qt5 path in
  docker/deploy-linux.sh is stale). Written for Qt 6.1; built here against the tree's 6.12. QML uses QtQuick.Controls
  Material and QtCharts (rundeps: qt6-qtdeclarative, qt6-qtcharts).
- System libraries: FFTW3, Eigen (5.0.1; `find_package(Eigen3)`), PortAudio, ALSA, libpulse, freetype,
  libsamplerate, toml++.
  - freetype and libsamplerate are bundled in external/ and built with add_subdirectory: replaced by the system's
    (sed, checked) and the copies deleted.
  - toml++ is a git submodule (2.3.0, commit b11f28af), empty in the tarball. The system's 3.5.2 is used: the
    2.3.0 headers do not compile with libc++ (std::add_const_t without <type_traits>), and the calls config.cpp
    makes (node_view, insert/insert_or_assign, value<T>, ref<T>, array::resize, parse(istream, path), operator<<)
    were syntax-checked against 3.5.2 (clang++ -fsyntax-only). No source change needed: the include path to the
    empty submodule stays and finds nothing.
  - Kept bundled: Armadillo headers (external/armadillo; not in the tree; header-only use in gci/sigma.cpp, whose
    object was compiled here and needs no BLAS/LAPACK symbols), rpmalloc's rpcxx.h (header only, USING_RPMALLOC=0;
    upstream's own integration). oboe (Android) and the docker/ deploy submodules are not needed.
- ENABLE_TORCH is on, as in upstream's Linux build (docker/Dockerfile.linux): the "Deep" formant algorithm
  (DeepFormants, the TorchScript model resources/model.pt compiled into the binary) through libtorch, which the
  tree's `pytorch` package carries in site-packages/torch (TorchConfig.cmake found through Torch_DIR). pytorch is a
  build- and rundep: a 6-hour build that has not been built yet. pytorch now `provides` so:libtorch.so,
  so:libtorch_cpu.so and so:libc10.so, which the dependency scan treats as private (SPEC.md 5.6). To build without
  it: drop `pytorch` from the deps and ENABLE_TORCH (the Deep choice then falls back to Filtered LP, config.cpp).
  The model was saved by libtorch 1.7.1; TorchScript loads old models, not tried here.
- CMakeLists.txt changes (each a sed in setup with a check): no `-static-libstdc++ -lstdc++fs` (GCC's; libc++ has
  std::filesystem), no per-source `-flto` (only the compile step got it; LTO is not on in this tree), and the
  distribution's CFLAGS/CXXFLAGS are kept (upstream sets CMAKE_C(XX)_FLAGS instead of appending). No -march flags
  (upstream's -msse is commented out).
- libc++: src/analysis/linpred/autocorr.cpp and covar.cpp use std::fill without <algorithm> (sed adds it). Found with
  clang++ -fsyntax-only on every analysis/synthesis source against libc++, Eigen 5.0.1 and the FFTW/libsamplerate
  headers (Qt's QMutex stubbed). The Qt-using sources (context/, gui/, modules/, main.cpp) could not be checked
  here (no Qt headers on this host).
- No install rules upstream (AppImage via linuxdeploy): the binary, dist-res/in-formant.desktop and the 512 px icon are
  installed by hand, with the licences of the bundled Armadillo, rpmalloc and the Roboto font.
- Search words added to the desktop file: voice;formant;pitch;singing;speech;analysis;.

## Default audio

The Linux default backend is PortAudio (getDefaultAudioBackend, audiocontext.cpp; upstream disabled the ALSA and
PulseAudio backends as defaults for CPU use and latency). PortAudio opens its ALSA host API's default input and output
devices (portaudio.cpp: `hostApiInfo->defaultInputDevice`), i.e. the ALSA "default" PCM, which FenrirOS routes to
PipeWire's default source and sink. Nothing changed. The backend and device chosen in the settings are kept in its
configuration file (cfgpath's user config file "informant", under ~/.config).

## History (newest first)

- 3.1.2 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
