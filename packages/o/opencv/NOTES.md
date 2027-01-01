# opencv

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/opencv/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
r+1 (2026-11-17): builddep python-numpy, not python-numpy-devel: python-numpy keeps its headers inside the Python package directory (numpy/_core/include),
so no -devel package exists and the build was skipped ("needs python-numpy-devel, which is not built").
- 2026-12-25: 4.13.0 -> 5.1.0 (upstream major release; the user: majors before the world). Not built.
- 5.1.0 r1 (2027-01-01): the first build failed linking libopencv_imgproc (mold: undefined hb_raster_draw_* and
  hb_raster_image_*). OpenCV 5's putText needs HarfBuzz's raster library, and cmake/OpenCVFindHarfBuzz.cmake finds it
  (harfbuzz-raster.pc); opencv_contrib's freetype module then runs `ocv_check_modules(HARFBUZZ harfbuzz)`, which resets the
  cached HARFBUZZ_LIBRARIES to libharfbuzz alone before imgproc reads it. Setup renames the module's prefix to
  FT_HARFBUZZ. Tried with a configure of imgproc and freetype against this repository's harfbuzz 15.2.0: without the sed
  imgproc links libharfbuzz.so only, with it libharfbuzz-raster.so and libharfbuzz.so, and freetype is still built.
  Not built.
