# meshoptimizer

Arseny Kapoulkine's library for optimising and compressing triangle meshes (the EXT_meshopt_compression glTF extension),
and gltfpack, its glTF optimiser. Blender 5.3's glTF add-on uses it through its bridge library (intern/meshoptimizer_bridge,
WITH_MESHOPTIMIZER; `find_package(meshoptimizer)`, the target meshoptimizer::meshoptimizer).

- The newest release, 1.3; Blender 5.3.1 pins 1.1 for its own library builds. Every meshopt_ function Blender's bridge
  calls is in 1.3's meshoptimizer.h (checked against the 5.3.1 source).
- The shared library is the main build; the static one is a second build, installed first so the shared build's cmake
  files win (as draco does).
- gltfpack is built without its optional texture compression: that needs the Basis Universal and libwebp *source trees*
  (MESHOPT_GLTFPACK_BASISU_PATH, MESHOPT_GLTFPACK_LIBWEBP_PATH, built into it by add_subdirectory), not installed
  libraries. It still reads and writes glTF meshes, animations and textures as they are.

- 1.3 r1 (2027-01-01): new, for Blender 5.3.1. Not built.
- r2 (2027-01-01): r1's CMake package was half static: the static build was installed first, then the shared one,
  and CMake left the static build's export file in place ("Up-to-date"), so it declared the library STATIC while the
  release file named the .so (blender: "IMPORTED_LOCATION not set for imported target KTX::astcenc-sse2-static"). The
  static build now installs into its own directory, and only its libraries (libmeshoptimizer.a) are copied;
  the install checks the export declares SHARED. Not built.
