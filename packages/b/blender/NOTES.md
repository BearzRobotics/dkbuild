# blender

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/blender/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
r5 (2026-12-15): builddeps without python-numpy-devel: python-numpy keeps its headers inside the Python package directory (numpy/_core/include), so no -devel package exists
and the world run skipped blender ("needs python-numpy-devel, which is not built"); python-numpy is already in the list (same as opencv r+1).
2026-12-25: 5.1.2 -> 5.3.1 (upstream minor release; the pre-rebuild update batch). Not built.
r8 (2026-12-18): openpgl-devel (now packaged), for Cycles path guiding. r7 also stopped on "Freetype needs to be compiled with brotli support!": that is the freetype recipe.
r7 (2026-12-16): r6 got through the -C file and stopped at configure: "Could NOT find Embree (missing: _embree_LIBRARIES EMBREE_INCLUDE_DIR)" (FindEmbree.cmake, platform_unix.cmake:479).
blender_full.cmake turns WITH_CYCLES_EMBREE on and Embree is packaged (embree 4.4.1, >= the required 4.0.0), but embree-devel was not in builddeps, so no headers or libembree4.so were in the sandbox.
5.3.1: format-security.patch is gone: upstream has it (the patch applies in reverse to the 5.3.1 source).
r6 (2026-12-16): r5 stopped with "Not a file: /build/build_files/cmake/config/blender_full.cmake": cmake -C reads its file relative to the directory cmake is started in
(the source tree, /build/blender-5.1.2), not the build directory, so the "../" was one level too high. The file is given by its full path now.

r11 (2026-12-21): r10 stopped in the bundled draco: "no member named 'back_inserter' in namespace 'std'". Its encoder header uses
std::back_inserter without <iterator>, which libstdc++ forgives through other headers and libc++ does not (as with <vector> above).
r11, second try (2026-12-22): the build then stopped in modifiers/intern/MOD_grease_pencil_build.cc: its comparator takes `Pair &a, Pair &b`
(non-const), and the oneTBB here calls the comparator through a const object on const elements in parallel_sort (no matching function).
The comparator only reads, so the parameters become const references (the only one of the parallel_sort callers in 5.1.2 with
non-const parameters; the rest take values or const references).

- 5.3.1 r1 (2027-01-01): the first 5.3.1 build stopped in setup: "sed: can't read extern/draco/.../float_points_tree_encoder.h".
  Blender 5.3 no longer bundles Draco: the glTF add-on's compression libraries are now bridges (intern/draco_bridge,
  intern/meshoptimizer_bridge, intern/ktx_bridge, built as libbf_intern_{draco,meshopt,ktx}_bridge.so) linked to system
  draco, meshoptimizer and KTX-Software (WITH_DRACO, WITH_MESHOPTIMIZER, WITH_KTX; each is dropped with a warning when
  its library is missing). Changes:
  - the <iterator> edit in the bundled draco is gone with it;
  - the grease-pencil comparator edit is gone: 5.3.1 already takes `const Pair &a, const Pair &b` (the sed matched
    nothing and its check passed on upstream's text);
  - builddeps: draco, draco-devel, draco-static (draco's CMake package is in the main package under /usr/share/cmake,
    and its export also names libdraco.a, which CMake checks exists), meshoptimizer-devel and ktx-software-devel (new
    recipes: meshoptimizer 1.3, ktx-software 4.4.2);
  - install: system installs now put the bridges in /usr/lib/blender/5.3/scripts/addons_core/io_scene_gltf2, a library
    directory, so the move of libextern_draco.so out of /usr/share and its link back are gone; the install checks
    that the three bridges are there.
  Not built.
  With the r2 builds of meshoptimizer and ktx-software, configure passed and compiling stopped in
  editors/asset/intern/asset_indexer_remote_listing_v1.cc: std::from_chars without <charconv> (libc++). Setup adds the
  include; no other file in source/ or intern/ calls from_chars without it. Not built.

2027-01-01: the build failed in volume_grid_file_cache.cc: OpenVDB 14's io::File::open() has no delay_load argument (delayed loading was removed). Blender's delay_load is always false, so the call becomes open(); the same in cycles/hydra/field.cpp. Not built.

2027-01-01: the next run failed in node_geo_foreach_geometry_element.cc: "no member named 'format' in namespace 'fmt'". fmt 12's fmt/core.h includes only fmt/base.h (the heavy core needs FMT_DEPRECATED_HEAVY_CORE); fmt::format is in fmt/format.h. Every file in source/ and intern/ that includes fmt/core.h (either spelling) includes fmt/format.h instead; the others got format.h through other headers. Not built.
