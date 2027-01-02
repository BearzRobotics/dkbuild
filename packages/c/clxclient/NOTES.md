# clxclient

Fons Adriaensen's C++ X11 widget library (Xlib and Xft: windows, buttons, sliders, meters, text input, X resources),
the GUI toolkit of zita-at1, zita-rev1, zita-dpl1, ebumeter and aeolus. `clxclient.h` includes `clthreads.h`, so
programs need clthreads-devel too. A plain Makefile, no pkg-config file.

Licence: LGPL-2.1-or-later (every source file's header; COPYING is the LGPL-2.1 text).

## Decisions

Makefile changes (in the recipe, each with its check), the same as clthreads' and zita-convolver's: no
`-march=native`, no `ldconfig` at install, and the `libclxclient.so.3` SONAME link the install forgets.
`LIBDIR=/usr/lib` (the default is lib64 on x86_64). The static library is made from the same objects with `llvm-ar`.
The Makefile runs `pkgconf --cflags freetype2` (hostdeps pkgconf). `clang++ -fsyntax-only -march=x86-64` passes on
every source file against the repository's libx11, libxft and freetype headers.

## History (newest first)

- 3.9.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
