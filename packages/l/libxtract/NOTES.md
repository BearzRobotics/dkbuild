# libxtract

LibXtract (Jamie Bullock): a C99 library of audio feature extraction functions: statistics (mean, variance, skewness,
kurtosis), spectral features (centroid, spread, rolloff, flatness, tonality, inharmonicity, MFCC, Bark coefficients,
chroma, constant-Q), pitch (autocorrelation, McLeod, wavelet f0), onset-related deltas and, since 1.2, many time-series
descriptors (entropies, fractal dimensions, Hjorth parameters, moving statistics). Each feature is a function with
the same signature, also reachable through the `xtract[]` table. Used by Vamp, Pd and Max objects; here for
reference by anyone building on it (vamp-plugin-libxtract does not link it, see below).

## Source

Tag v1.6.0 (2026-11-16), the latest release. The project came back to life in 2026 (v1.0.0 to v1.6.0 between April
and November 2026): CMake build (the autotools build is gone), a major.minor soname (libxtract.so.1.6), return codes
as API, and from 1.6 "1.x releases keep source compatibility".

## Build

CMake, twice (as in packages/a/ada): the shared library with the tests, then a static tree whose libxtract.a is
installed by hand (BUILD_SHARED_LIBS picks one kind). The FFT is the vendored Ooura FFT on Linux (USE_OOURA; FFTW is
not used any more). `-fopenmp-simd` only enables `#pragma omp simd` hints, no OpenMP runtime. No CPU flags beyond the
baseline.

Left out: the SWIG bindings (Python, Java, Node.js). Upstream's swig/CMakeLists.txt builds them only to run its own
binding tests and has no install rule; there is nothing to install. Examples are not installed either.

Checked on the workstation (musl, clang): every source of src/ passes `clang -fsyntax-only -std=c99 -march=x86-64`,
and the test.toml program, compiled with the library's sources, prints mean 2.50 and f0 440.

## Licences

LibXtract: Zlib (LICENSE). Compiled in (DEPENDENCIES.md): the Ooura FFT (Takuya Ooura's terms: use, copy, modify and
distribute for any purpose; no SPDX identifier, LicenseRef-Ooura-FFT here), dywapitchtrack (MIT; its notice must
follow binaries: installed as dywapitchtrack.txt, the file's header comment) and c-ringbuf (CC0-1.0).

## Why vamp-plugin-libxtract does not use it

The Vamp plugins enumerate every value of LibXtract's feature enum below XTRACT_FEATURES and skip a fixed list. 1.x
inserted many features into that enum (about 130 now, against the 60 the plugin knows), some with argument
structures the plugin does not fill in. Linked against 1.6 the plugin would offer them all, untested. So
vamp-plugin-libxtract compiles in the LibXtract commit its repository pins, as upstream's Makefile and the Vamp Plugin
Pack do (cf. packages/v/vamp-plugin-libxtract/NOTES.md).

## History (newest first)

- 1.6.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
