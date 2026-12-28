# opentoonz

OpenToonz: 2D animation (https://opentoonz.github.io). Built as upstream's doc/how_to_build_linux.md says: first its own
modified libtiff 4.0.3 (the system's lacks features OpenToonz uses), then toonz/sources with CMake. The crash handler's
backtrace is glibc's (execinfo.h); on musl it records no stack. Not built yet: expect first-build fixes.

## History (newest first)

- 1.8.0 r2 (2026-12-28): -DCMAKE_INSTALL_RPATH=/usr/lib/opentoonz: OpenToonz installs its own libraries (libtoonzlib,
  libimage, libtfarm ...) in /usr/lib/opentoonz, and nothing led the loader there: OpenToonz, tcomposer, tcleanup and
  tconverter did not start on the test machine ("Error loading shared library libcolorfx.so"). Not built.
