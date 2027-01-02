# opencl-clhpp

Khronos' OpenCL C++ bindings, the header-only `CL/opencl.hpp` (and the older name `CL/cl2.hpp`, which now only
includes it). Written for OpenVINO: its GPU plugin and its public `openvino/runtime/intel_gpu/ocl/ocl.hpp` (used by
Intel's Audacity module for OpenCL remote tensors) include `<CL/opencl.hpp>`. opencl-headers has only the C headers.

- Release tag v2026.12.21, the same release as the tree's opencl-headers.
- Installed by hand: upstream's CMake wants opencl-headers' CMake package (OpenCLHeadersConfig), which the
  opencl-headers recipe does not install, and its pkg-config file `Requires: OpenCL-Headers`, which no package
  provides. Nothing needs either; the headers are all there is.
- Everything is in `opencl-clhpp-devel` (it depends on opencl-headers-devel, which the header includes).

## History (newest first)

- 2026.12.21 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written for openvino. Not built.
