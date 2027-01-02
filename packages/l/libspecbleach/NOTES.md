# libspecbleach

Luciano Dato's C library for spectral noise reduction: the engine of noise-repellent (packages/n/noise-repellent).
A denoiser that learns a noise profile (from a passage of noise alone) or estimates it adaptively, then reduces it
per frequency bin with masking, transient and tonal protection, whitening, NLM/BM3D/DFTT smoothing. Plain C17,
CMake, no dependencies (pffft, vendored, does the FFTs; threads for an internal worker pool).

Installed: libspecbleach.so.0.5 and libspecbleach_extras.so.0.5 (the optional "extras" layer: stereo groups, profile
migration), their headers, specbleach.pc and specbleach-extras.pc, the CMake package config, and (in
libspecbleach-static) both archives.

## Source

Release tag v0.5.0 (2026-12-13), the latest. The tarball is 7 MB, most of it test WAV files (tests/test_data).
The docs/audio-plugins.md row said meson and fftw: 0.5.0 is CMake with its own pffft copy.

## Build choices

- `SPECBLEACH_BUILD_EXTRAS=ON`: noise-repellent links libspecbleach_extras (it asks pkg-config for
  specbleach-extras when built against the system library).
- Static too: CMake builds one kind per tree, so a second tree (build-static, BUILD_SHARED_LIBS=OFF) gives the two
  archives; only they are installed from it (its CMake export files describe static targets and would replace the
  shared ones), as cmark does.
- AVX: nlm_filter_avx.c is compiled with -mavx, but only called when `__builtin_cpu_supports("avx")` says so
  (nlm_filter.c), so the library runs on plain x86-64; ENABLE_AVX stays on (upstream's default).
- CMakeLists.txt (sed + grep): that AVX file is its own STATIC library linked PRIVATE into libspecbleach; with
  BUILD_SHARED_LIBS=OFF, `install(EXPORT)` then fails ("requires target specbleach_avx that is not in any export
  set"). Made an OBJECT library whose objects are added to libspecbleach with `target_sources`, in both trees.
  The shared library is the same either way.
- pffft stays vendored: it is not packaged, upstream compiles it into the library with hidden symbols, and it is
  an unversioned fork (Dario Mambro's pffft with Hayati Ayguen's changes).
- Tests: `ENABLE_TESTS=ON` in the shared tree; ctest runs 41 (unit and integration, upstream's CI set) plus two
  that read WAV files with libsndfile (checkdeps). No display or network.
- Checked on the maintainer's machine (2027-01-01, not a dkbuild build; musl, clang, -march=x86-64): with the sed,
  both trees configure and build, the static install has the AVX code inside libspecbleach.a, all 41 tests pass
  (about 4 minutes; no libsndfile there, so the two WAV tests were not built), and upstream's simple_embed example
  reduces its test signal (RMS 0.179 → 0.058). The test.toml program passed against that build.

## Licences

LGPL-2.1-or-later (LICENSE, the source headers). thirdparty/pffft: BSD-3-Clause-style (Julien Pommier's pffft, with
the FFTPACK licence of UCAR/NCAR), installed as pffft-LICENSE.txt.

## History (newest first)

- 0.5.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
