# openvino

Intel's OpenVINO toolkit 2026.5.1 (latest release, 2026-12-09; Apache-2.0): a runtime that loads neural network
models (its own IR, ONNX, TensorFlow, TensorFlow Lite, PaddlePaddle, PyTorch/JAX through Python, GGUF) and runs
them on a device plugin. Written as the first step of the chain for Intel's AI module for Audacity 3
(audacity3-openvino: music separation, noise suppression, Whisper transcription, super resolution), which links
the C++ runtime and runs its models on the CPU or an Intel GPU.

## What is built

- Runtime: libopenvino (C++) and libopenvino_c (C API).
- Plugins, in /usr/lib/openvino-2026.5.1 (libopenvino finds them there, `get_compiled_plugin_path`): CPU
  (intel_cpu, with oneDNN and MLAS), GPU (intel_gpu, OpenCL, with oneDNN for GPU; in `openvino-intel-gpu`), AUTO
  and MULTI (auto), HETERO, BATCH (auto_batch), the proxy plugin, and the template plugin. Upstream builds the
  template plugin but installs it only with its tests; it is copied beside the others (a reference plugin for
  plugin writers, running everything with the reference implementations; `core.register_plugin(path, "TEMPLATE")`).
- Frontends: IR, ONNX, TensorFlow, TensorFlow Lite, PaddlePaddle, PyTorch, JAX, GGUF (upstream's defaults; the
  PyTorch and JAX frontends take graphs that the Python package decodes).
- Python API (`openvino-python`): the `openvino` package with its native modules, the model converter `ovc`
  (`/usr/bin/ovc`, a wrapper for `python3 -m openvino.tools.ovc`, the entry point pip would make) and the Python
  benchmark tool (`python3 -m openvino.tools.benchmark.main`). A small `openvino-2026.5.1.dist-info` is written by
  hand so that `importlib.metadata.version("openvino")` answers (ovc and optimum-intel ask).
- `benchmark_app` (the C++ sample; upstream builds every C++ sample and installs only their sources) in /usr/bin.
  The sample sources themselves are not installed (the CONDA-FORGE layout leaves them out).

Layout: `CPACK_GENERATOR=CONDA-FORGE`, upstream's layout for distributions that bring their own dependencies
(cmake/developer_package/packaging/common-libraries.cmake): /usr/lib, /usr/lib/openvino-<version>,
/usr/lib/cmake/openvino<version> (found by `find_package(OpenVINO)`: CMake matches `<name>*` case-insensitively),
/usr/lib/pkgconfig/openvino.pc, /usr/include/openvino. The default archive layout (runtime/lib/intel64, python/,
setupvars.sh) is for unpacking in one directory; the RPM layout asks for `rpm` at configure time.
Libraries are versioned 2026.5.1 with the soname `lib….so.2651`.

## Dependencies: system or pinned

System (upstream's `ENABLE_SYSTEM_*` switches): onetbb (TBB threading), pugixml, protobuf (35.1, shared:
`Protobuf_USE_STATIC_LIBS=OFF`; upstream wants ≥ 26; the ONNX, Paddle and TensorFlow frontends use its lite
library), snappy (TensorFlow frontend), OpenCL (ocl-icd, opencl-headers, and the new opencl-clhpp for
`CL/opencl.hpp`), nlohmann-json (found by `find_package`), rapidjson (GPU plugin), pybind11 ≥ 3.0.1
(python-pybind11 3.1.0).

Git submodules of the tag, pinned by the commit the tag records, each a GitHub archive with its sha256, unpacked
into the submodule's directory in `setup`:

| submodule | repository | commit | why not the system's |
|---|---|---|---|
| src/plugins/intel_cpu/thirdparty/onednn | openvinotoolkit/oneDNN | 12bc410b | Intel's fork, built static into the CPU plugin |
| src/plugins/intel_cpu/thirdparty/mlas | openvinotoolkit/mlas | d1bc25ec | not packaged (onnxruntime's MLAS) |
| src/plugins/intel_gpu/thirdparty/onednn_gpu | oneapi-src/oneDNN | ea401d0e | a pinned oneDNN, static in the GPU plugin |
| src/plugins/intel_gpu/thirdparty/TernOCL | libxsmm/TernOCL | 43ce83e1 | OpenCL kernels embedded as strings |
| thirdparty/xbyak | herumi/xbyak | 431abd86 | not packaged (header-only); `find_package(xbyak)` would take it |
| thirdparty/ittapi/ittapi | intel/ittapi | ca45fef1 | not packaged; ITT tracing (`ENABLE_PROFILING_ITT=BASE`, upstream's default) |
| thirdparty/onnx/onnx | onnx/onnx | 2bb50465 | no ONNX C++ library in the tree (python-onnx is Python only); built static into the ONNX frontend against the system protobuf |
| thirdparty/flatbuffers/flatbuffers | google/flatbuffers | 595bf000 | flatbuffers is not packaged; headers and the build-time `flatc` for the TensorFlow Lite frontend |
| thirdparty/gflags/gflags | gflags/gflags | 8f30ebfb | the samples build it static through `add_subdirectory` (no system switch) |
| thirdparty/zlib/zlib | madler/zlib | 51b7f2ab | the samples' cnpy builds it static (no system switch) |

Not used: protobuf, pugixml, snappy, OpenCL ICD loader/headers/CLHPP, pybind11, nlohmann json (system);
level-zero, level-zero-npu-extensions, yaml-cpp (NPU only); gtest, ncc (tests, style checks); ComputeLibrary,
kleidiai, xbyak_riscv (ARM/RISC-V); libxsmm (`ENABLE_SNIPPETS_LIBXSMM_TPP`, off upstream); ipf (Windows);
liburing (`ENABLE_IO_URING`, off upstream); telemetry (below).

## Turned off, with the reason

- **NPU plugin** (`ENABLE_INTEL_NPU=OFF`): it drives the NPU of Intel Core Ultra processors through Level Zero and
  needs Intel's NPU user-mode driver and compiler (linux-npu-driver) at run time; neither level-zero nor that
  driver is in the tree, and the build server has no NPU. Packaging level-zero and linux-npu-driver would bring it.
- **TBBBind 2.5** (`ENABLE_TBBBIND_2_5=OFF`): upstream downloads it as a prebuilt glibc binary
  (cmake/dependencies.cmake). Without it TBB does not pin streams to NUMA nodes/core types on hybrid CPUs.
- **Node.js API** (`ENABLE_JS=OFF`): fetches node-api headers at configure time (FetchContent) and is installed
  only for npm packaging.
- **Telemetry**: the Python package `openvino-telemetry` (thirdparty/telemetry, Google Analytics behind an opt-in
  question) is not shipped. `ENABLE_PYTHON_PACKAGING` (which would install it) is off; ovc falls back to its
  built-in stub (`openvino/tools/ovc/telemetry_utils.py` catches the ImportError). The C++ runtime sends nothing.
- **Tests, clang-format, ncc, cpplint, warnings as errors**: development only (`!check`).
- **Static libraries** (no `-static` subpackage): OpenVINO's static build (`BUILD_SHARED_LIBS=OFF`) is a different
  product, not a by-product: one monolithic library with the plugins and frontends linked in and chosen at build
  time, made by a second configure and build of the whole tree (hours on the build server). The shared build loads
  its plugins with dlopen; nothing in the tree links OpenVINO statically. Left out for that reason; a maintainer
  decision if wanted.

## CPU

x86-64 without AVX2 keeps working. The runtime core is built at the distribution's baseline. The files with
SSE4.2/AVX2/AVX-512 code (`cross_compiled_file`) are compiled once per instruction set and chosen at run time
(`ENABLE_SSE42`, `ENABLE_AVX2`, `ENABLE_AVX512F` stay on). oneDNN, whose kernels are generated at run time (JIT,
xbyak) for the CPU found, is built with `DNNL_ARCH_OPT_FLAGS=""`: its default `-msse4.1` for the whole library is
what its own documentation tells distributions to turn off (cmake/options.cmake). The CPU plugin's stated minimum
is SSE4.2 (Intel's system requirements); the build server's i7-920 (Nehalem) has SSE4.2 but no AVX, so the CPU
plugin runs there on its SSE4.1/4.2 JIT paths, slowly. Two places keep a fixed flag: the GPU plugin compiles
`graph/impls/cpu/detection_output.cpp` with `-msse4.2` (only loaded with a GPU, on machines that have it) and the
GPU plugin's oneDNN ExternalProject keeps oneDNN's `-msse4.1` (same).

## musl

No glibc-only code on the paths built: `malloc_trim()` calls are under `OPENVINO_GNU_LIBC` (upstream detects musl,
cmake/developer_package/target_flags.cmake, and sets `OPENVINO_MUSL_LIBC`), `gnu/libc-version.h` is under
`__GLIBC__`; no execinfo, mallinfo, dlinfo or RTLD_DEEPBIND in src/. Neither Alpine nor Chimera packages OpenVINO
(checked 2027-01-01); Arch (AUR, glibc) was the reference for the switches. What libc++ 23 and clang say shows in
the first build.

## GPU

The GPU plugin (`openvino-intel-gpu`) needs an OpenCL driver for Intel graphics at run time: Intel's
compute-runtime (NEO), which is not in the tree. Without one the plugin reports no device and OpenVINO uses the
CPU. Mesa's rusticl is not a substitute OpenVINO supports.

## Models for Audacity

Not here: the audacity3-openvino-models-* packages, in /usr/lib/openvino-models.

## History (newest first)

- 2026.5.1 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
