# clthreads

Fons Adriaensen's small C++ library of threads (P_thread, A_thread) and inter-thread messaging (ITC_mesg, ITC_ip1q,
ITC_ctrl): the base of his JACK programs (zita-at1, zita-rev1, zita-dpl1, ebumeter, aeolus, ...) and of clxclient.
A plain Makefile, no pkg-config file: programs link `-lclthreads` and include `clthreads.h`.

## Licence

The source files' headers say GPL-2.0-or-later; the tarball's COPYING is the LGPL-2.1 text. The headers are the
grant and they win, so the recipe says GPL-2.0-or-later; both texts allow what the packages here do.
Maintainer's call if another reading is wanted.

## Decisions

Makefile changes (in the recipe, each with its check), the same as zita-convolver's: no `-march=native`, no
`ldconfig` at install, and the `libclthreads.so.2` SONAME link the install forgets. `LIBDIR=/usr/lib` (the
default is lib64 on x86_64). The static library is made from the same objects with `llvm-ar`, as the Makefile has no
rule for one. `clang++ -fsyntax-only -march=x86-64` passes on every source file (host libc++ headers).

## History (newest first)

- 2.4.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
