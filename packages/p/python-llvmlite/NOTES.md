# python-llvmlite

llvmlite: a small Python binding to LLVM (IR builder, MCJIT/ORC JIT, target machines), made for Numba. Needed by
python-numba, which python-librosa needs (vocalscope, and voicelab in docs/audio-plugins.md).

- Version: 0.50.0, the newest release on PyPI; its sdist is used. It supports Python 3.10 to 3.15.
- LLVM: llvmlite 0.50 builds only against LLVM 22 (`LLVMLITE_SUPPORTED_LLVM_VERSION_DEFAULT 22` in
  ffi/CMakeLists.txt; anything else is a fatal CMake error unless `LLVMLITE_SKIP_LLVM_VERSION_CHECK` is set, which
  upstream does not support). The tree's llvm is 23, so it builds against `llvm22` (packages/l/llvm22, LLVM 22.1.8
  libraries under /usr/lib/llvm22, written for Zig), found through `CMAKE_ARGS=-DLLVM_DIR=...` (ffi/build.py passes
  CMAKE_ARGS to cmake). The maintainer approved an LLVM 22 for this (2027-01-02).
- Linking: static, as upstream's wheels are (`LLVMLITE_SHARED` off, the default): the LLVM component libraries
  (mcjit, orcjit, OrcDebugging, AsmPrinter, every target's CodeGen and AsmParser) go into libllvmlite.so, so llvm22 is a
  build dependency only. The install step checks that libllvmlite.so has no NEEDED entry for an LLVM library. What
  remains at run time is libc++, zlib and zstd (LLVMSupport uses both).
- RTTI follows LLVM's (llvm22 is built without it, so llvmlite gets -fno-rtti); LTO is upstream's default (on).
  IntelJITEvents is probed and not found (llvm22 does not build it); that only affects VTune profiling.
- Tests: upstream's suite (llvmlite.tests, 393 tests) runs in check against the built wheel, without test_libm: it
  passes `ctypes.util.find_library("m")` to the loader, and that is None on musl (libm is part of libc).
- Tried on the build host (2027-01-02, not a package build): libllvmlite.so configured and linked against the llvm22
  package's files (extracted from repo/ into a scratch prefix) with clang 23, and the test suite passed (373 passed,
  19 skipped, test_libm deselected).
- Licences: llvmlite BSD-2-Clause; LICENSE.thirdparty is LLVM's Apache-2.0 WITH LLVM-exception (code from LLVM in
  the tree, and the LLVM linked in).

## History (newest first)

- 0.50.0 r1 (2027-01-02, the maintainer: an LLVM 22 for llvmlite): written. Not built.
