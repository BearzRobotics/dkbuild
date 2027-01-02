# projectm

libprojectM 4: the music visualizer library (a reimplementation of Winamp's Milkdrop, reading `.milk` presets), with
its playlist library. C API (`projectM-4/projectM.h`, pkg-config `projectM-4` and `projectM-4-playlist`, CMake
`projectM4`). Written for ultrastar-deluxe, whose visualisation (projectM 4.0 or newer) is optional upstream and is
built here. Named as Arch and Alpine name it (`projectm`).

Source: the release asset `libprojectM-4.1.8.tar.gz` (v4.1.8 is the latest release, 2026-10-06), which includes the
vendored projectm-eval (the Milkdrop expression evaluator), hlslparser and SOIL2 (nothing else packages them; they
are compiled into libprojectM as object libraries, upstream's default) and GLM, which is replaced by the system glm.
Presets are not in the library's tarball (only test presets): programs bring their own (ultrastar-deluxe ships a set
in its game data).

Shared and static: CMake builds one kind per tree, so the static archives come from a second tree (`build-static`,
PIC), as packages/a/ada does. The installed CMake config describes the shared library.

Not built: the SDL2 test UI (`ENABLE_SDL_UI`, a developer tool), the documentation (doxygen and Sphinx), the
`ENABLE_CXX_INTERFACE` C++ symbols (upstream: experimental, not portable).
Tests: the libprojectM and playlist unit tests (GoogleTest, `ctest`).

## History (newest first)

- 4.1.8 r1 (2027-01-01, the user: voice/singing apps): written for ultrastar-deluxe. Not built.
