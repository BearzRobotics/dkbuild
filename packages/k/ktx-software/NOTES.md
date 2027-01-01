# ktx-software

The Khronos Group's KTX (Khronos Texture) library, libktx, and its command-line tools (`ktx`, `toktx`, `ktx2check` ...):
reads and writes KTX 1 and KTX 2 textures, with Basis Universal and ASTC encoders. Blender 5.3's glTF add-on uses it
through its bridge library (intern/ktx_bridge, WITH_KTX; `find_package(Ktx)`, the target KTX::ktx) for KHR_texture_basisu.
Blender 5.3.1 pins 4.4.2, the newest release.

Build choices (the setup's comment names them):
- `KTX_GIT_VERSION_FULL=v4.4.2`: cmake/version.cmake and scripts/mkversion otherwise ask git, and the tag archive has no
  .git (upstream's own comment: "This property can be passed to cmake when building from tar.gz").
- ETC decoding (`KTX_FEATURE_ETC_UNPACK`) off, for its licence: etcdec.cxx is under Ericsson's LicenseRef-ETCSLA, which
  allows use "only for the purpose of ... products ... used for compression and/or decompression according to the
  Khronos standard specifications OpenGL, OpenGL ES and WebGL" (LICENSES/LicenseRef-ETCSLA.txt); Debian and Fedora leave
  it out too. libktx then cannot decode ETC1/ETC2 textures to RGBA in software for GL drivers without ETC support.
- `BASISU_SUPPORT_SSE` off: it adds -msse4.1 to every file of libktx, not only the SSE code paths, above the x86-64
  baseline. Basis Universal's encoder uses its scalar code instead.
- The ASTC encoder for SSE2 (`ASTCENC_ISA_SSE2`): upstream picks AVX2 when none is named, which the baseline lacks. The
  setup checks the cache for it.
- Tests (vendored googletest and test images), load-test apps, docs (Doxygen), Java and Python bindings are not built.
- The shared library and the tools are the main build; the static library is a second build without tools, installed
  first so the shared build's cmake files win (as draco does). The tools use their bundled fmt and cxxopts.

- 4.4.2 r1 (2027-01-01): new, for Blender 5.3.1. Not built.
  The first build stopped in the bundled fmt (11.2.0, built for the tools): format.h uses malloc and free without
  <cstdlib>, which libc++ does not include through other headers. Setup adds the include (as later fmt releases have
  it). Not built.
  The next run built and installed everything and stopped at the recipe's own check: the CMake package is in
  /usr/lib/cmake/ktx, not .../KTX (find_package matches the directory name without regard to case). Not built.
- r2 (2027-01-01): r1's CMake package was half static: the static build was installed first, then the shared one,
  and CMake left the static build's export file in place ("Up-to-date"), so it declared the library STATIC while the
  release file named the .so (blender: "IMPORTED_LOCATION not set for imported target KTX::astcenc-sse2-static"). The
  static build now installs into its own directory, and only its libraries (libktx.a, libastcenc-sse2-static.a) are copied;
  the install checks the export declares SHARED. Not built.
