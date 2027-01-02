# python-soxr

python-soxr: NumPy-array resampling with libsoxr (the SoX resampler): one-shot `soxr.resample()` and streaming
`ResampleStream`. It is librosa's default resampler (`librosa.load(sr=...)`, `librosa.resample`).

- Version: 1.2.0, the newest release on PyPI; its sdist is used (scikit-build-core + nanobind, stable ABI cp312).
- libsoxr: the system's (packages/s/soxr, 0.1.3), through upstream's `USE_SYSTEM_LIBSOXR` option, instead of the
  libsoxr copy in the sdist (libsoxr/, built statically into the module by default). The install step checks that
  the module links libsoxr.so.0.
- The type stub (soxr_ext.pyi) is generated at build time by importing the module (nanobind_add_stub).
- Tests: upstream's tests/ run in check against the built wheel.
- Tried on the build host (2027-01-02, not a package build): the wheel built against the repository's soxr,
  nanobind and scikit-build-core packages, linked libsoxr.so.0, and the tests passed (376 passed, 14 xfailed).
- Licence: LGPL-2.1-or-later.

## History (newest first)

- 1.2.0 r1 (2027-01-02, the maintainer: an LLVM 22 for llvmlite): written for python-librosa. Not built.
