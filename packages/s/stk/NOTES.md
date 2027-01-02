# stk

The Synthesis ToolKit in C++ (Perry Cook, Gary Scavone; MIT): physical-model instruments and DSP classes. LMMS's
"Mallets" instrument is built on it and reads STK's wave tables from `/usr/share/stk/rawwaves` (LMMS looks in
`<bindir>/../share/stk/rawwaves/`), the path compiled in here with RAWWAVE_PATH, as Arch does.

Built with autotools (the library is `libstk-5.0.1.so` with that soname, as other distributions ship it); the
CMake files in 5.0.1 make an unversioned `libstk.so` and still say 4.6.1. Only `src/` is built (the library); the
demo projects are not installed. The static library is built by default but `make install` leaves it out; the recipe
installs it.

configure.ac replaces CXXFLAGS with its own `-O3` (upstream's choice, "overwrite default"), so the system's
CXXFLAGS do not reach this build. Left as upstream wrote it.

## History (newest first)

- 5.0.1 r1 (2027-01-01, the user: music apps, for LMMS): written. Not built.
