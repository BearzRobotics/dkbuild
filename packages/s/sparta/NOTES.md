# sparta

SPARTA (Leo McCormack, Aalto University): spatial audio plugins on the Spatial_Audio_Framework (SAF), made with JUCE 8
and CMake. 17 on Linux: 6DoFconv, ambiBIN, ambiDEC, ambiDRC, ambiENC, ambiRoomSim, array2sh, beamformer,
binauraliser, binauraliser_nf, decorrelator, matrixconv, multiconv, panner, pitchShifter, rotator, spreader.
Built here: LV2 (/usr/lib/lv2/sparta_<name>.lv2) and VST3 (/usr/lib/vst3/sparta_<name>.vst3), upstream's Linux
release formats. dirass, powermap and sldoa need JUCE's CameraDevice, which JUCE does not have on Linux: upstream's
CMake leaves them out there (upstream's own Linux release has them neither).

## Source

Tag v1.8.2 (release of 2026-01-25), the latest. Submodules at the commits the tag records: SDKs/JUCE 29396c22 =
JUCE's tag 8.0.12 (the tag archive); SDKs/Spatial_Audio_Framework 18fd5aba, a commit on SAF's master (SAF 1.3.5 by
saf.h; SAF's own tags stop at 1.3.4). The commit is the SAF this release was made and tested with, so it is used as
recorded (not a snapshot choice of ours).

## BLAS/LAPACK: OpenBLAS, no Intel MKL

SAF needs a CBLAS and LAPACK(E) "performance library". Upstream's default for x86-64 Linux is Intel MKL (with IPP);
SAF also supports OpenBLAS with LAPACKE ("good option, works on everything"). The tree's openblas (0.3.34,
DYNAMIC_ARCH: kernels for every x86-64 CPU picked at load time) builds LAPACK and LAPACKE into libopenblas and
installs cblas.h, lapacke.h and lapack.h in /usr/include/openblas. So: SAF_PERFORMANCE_LIB=
SAF_USE_OPEN_BLAS_AND_LAPACKE, OPENBLAS_LIBRARY and LAPACKE_LIBRARY both /usr/lib/libopenblas.so (there is no
separate liblapacke), OPENBLAS_HEADER_PATH=/usr/include/openblas. SAF's docs suggest pairing OpenBLAS with FFTW for
the FFT (SAF_USE_FFTW, fftw3f), done here.

Only with MKL/IPP (so not here): MKL's and IPP's own vectorised helpers and IPP's resampler and FFT; SAF falls back
to its portable C code (kissFFT is replaced by FFTW here; the speex resampler is SAF's bundled one). Every plugin is
built; no plugin needs MKL.

SAF_ENABLE_SIMD (SSE3/AVX2/AVX-512 fallbacks) stays off: it adds -march=native to all of SAF's files, which would tie
the package to the build machine. SAF's -ffast-math option is not applied upstream either (the CMake tests
SAF_ENABLE_FAST_MATH_FLAG, the option is named SAF_USE_FAST_MATH_FLAG).

## Build choices

- The SOFA reader module (the binaural plugins load SOFA HRTF files) is on, as SPARTA sets it, with SAF's bundled
  libmysofa and zlib (SAF's CMake has no switch for the system zlib; netcdf is the other choice and is off).
- COPY_PLUGIN_AFTER_BUILD is TRUE in every plugin's CMakeLists (JUCE would copy each plugin into the build user's
  ~/.lv2, ~/.vst3): a sed sets it FALSE.
- **musl**: JUCE 8.0.12 predates JUCE's own musl fixes (8.0.13 has them): the same four edits as the qdelay, stochas
  and proteus recipes (execinfo.h, stat64, the glibc nl_langinfo keys). JUCE's files have CRLF line ends.
- SAF is C11 without CMAKE_C_EXTENSIONS OFF, so CMake compiles it -std=gnu11, which is what makes musl's math.h
  declare jn()/yn() and M_PI (saf_utility_bessel.c, libmysofa): with strict -std=c11 those two files fail.
- CPU: no -march or SIMD flags besides SAF_ENABLE_SIMD; SAF's SIMD code is only under SAF_ENABLE_SIMD.
- No standalones: upstream does not build or distribute them.
- Tests: SAF's unit test program reads a SOFA file from a path on the author's own disk
  (test__sofa_reader_module.c); SPARTA has none: `!check`.
- `jobs:8`: 17 JUCE plugins in two formats.

## AppStream add-on (files/org.fenriros.plugins.sparta.metainfo.xml)

Extends `ardour9`, `carla`, `lmms`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`, `element`, `com.giadamusic.Giada`.
Not Audacity: most plugins need more channels than an Audacity track has.

## Licences

- SPARTA: GPL-3.0-or-later (LICENSE, source headers). Inter fonts (compiled in): OFL-1.1.
- SAF: ISC for the core modules used here (LICENSE.md; the GPL-2.0 optional modules, tracker and HADES, are not
  built). Bundled in SAF: afSTFT (MIT), md_malloc (MIT), convhull_3d (MIT), kissFFT (BSD-3-Clause), speex resampler
  (BSD-3-Clause), libmysofa (BSD-3-Clause), zlib (Zlib); their licence files are installed.
- JUCE 8: AGPL-3.0-only (the open-source option), so the plugins as distributed are under AGPL-3.0 as well.

## Checked

On the host (clang 23.1.8, musl, `-std=gnu11 -march=x86-64 -fsyntax-only`, with the repository's openblas-devel and
fftw-devel headers): all 57 C files of SAF's framework and all 40 of its examples compile with
SAF_USE_OPEN_BLAS_AND_LAPACKE, SAF_USE_FFTW and the SOFA reader. Not checked: the plugins' C++ (needs JUCE's
generated headers), configure, linking, the build.

## History (newest first)

- 1.8.2 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
