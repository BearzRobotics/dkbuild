# python-numba

Numba: a JIT compiler for Python functions over NumPy arrays (`@njit`, `prange`, `@vectorize`), built on llvmlite.
Needed by python-librosa (vocalscope; voicelab in docs/audio-plugins.md).

- Version: 0.68.1, the newest release on PyPI; its sdist is used. It accepts Python >=3.10,<3.16 (setup.py's guard;
  the tree has 3.15) and NumPy >=1.22,<2.6 at run time, >=2.0 to build (the tree has 2.5.5). It needs llvmlite
  >=0.50,<0.51 (python-llvmlite 0.50.0).
- Threading layers: all three are built. `tbb` against onetbb (setup.py looks for include/tbb/tbb.h under the
  interpreter's prefix, i.e. /usr), `omp` against the LLVM OpenMP runtime (openmp; setup.py always compiles it with
  -fopenmp on Linux), and numba's own `workqueue`. The install step fails if tbbpool or omppool is missing, so a
  build root without onetbb-devel cannot quietly drop one.
- Tests: the full suite runs for hours. check runs numba.tests.test_builtins and test_threadsafety (about 140 tests,
  about two minutes on 4 processes) and a `prange` sum under each threading layer, against the built wheel.
- Tried on the build host (2027-01-02, not a package build): the C extensions built with clang 23 against the
  repository's numpy, onetbb and openmp packages (extracted into a scratch prefix), with the llvmlite 0.50 / llvm22 build
  described in python-llvmlite's NOTES.md; `@njit` and `prange` ran under omp, tbb and workqueue, and
  test_builtins and test_threadsafety passed.
- Licences (LICENSES.third-party): Numba BSD-2-Clause; vendored appdirs and cloudpickle pieces (MIT, BSD-3-Clause),
  NetworkX's dominance algorithm (BSD-3-Clause), CPython code (PSF-2.0), NumPy code (BSD-3-Clause),
  pythoncapi_compat.h (0BSD), and numba/cuda/cuda_fp16.h(pp), vendored from the CUDA Toolkit 11.2.2 under NVIDIA's
  licence, whose Attachment A lists them as redistributable (`LicenseRef-NVIDIA-CUDA-fp16-headers`). They are C
  headers used only when compiling for an NVIDIA GPU with the built-in CUDA target; they are kept as
  upstream ships them.

## History (newest first)

- 0.68.1 r1 (2027-01-02, the maintainer: an LLVM 22 for llvmlite): written. Not built.
