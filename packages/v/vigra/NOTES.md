# vigra

VIGRA computer vision library (C++ templates + the libvigraimpex image import/export library), the image engine of Hugin,
enblend/enfuse and several other tools. Written 2026-12-15 from the upstream CMake build. Not built yet: expect first-build fixes.
1.12.4 is the newest tagged release; upstream publishes no release tarballs, so this is the GitHub tag archive (Version-1-12-4).
On: OpenEXR (Hugin refuses a libvigraimpex without it), HDF5, Boost Graph, FFTW (double and float), JPEG/PNG/TIFF/zlib, and the
Python bindings (vigranumpy, using boost.python and numpy; if CMake does not find those it only prints "vigranumpy disabled",
so check the log of the first build for that line).
Off, with the reason: LEMON graph library (WITH_LEMON: not packaged; the Boost Graph back end covers the same algorithms),
the Doxygen/Sphinx manuals (BUILD_DOCS: they need doxygen and sphinx at build time and are 100 MB of HTML), the test programs
(BUILD_TESTS: the suite takes hours; the recipe has no check step).
r2 (2026-12-16): configure failed with 'The dependency target "doc_cpp" of target "PACKAGE_SRC_TAR" does not exist' (CMakeLists.txt:347). doc_cpp is only
defined when Doxygen is found (BUILD_DOCS is off here, for the reason above), but upstream adds the dependency unconditionally: a bug of upstream's
source-tarball helper target, which this package never builds. The sed makes the line conditional on the target; the grep proves it applied.

## History (newest first)

- 1.12.4 r4 (2026-12-28): scripts that name `python` on their first line name python3 after install, followed by a check
  that none is left. FenrirOS installs python3 only; dktest on the test machine found /usr/bin/vigra-config. Not built.
