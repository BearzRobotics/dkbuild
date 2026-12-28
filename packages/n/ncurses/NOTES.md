# ncurses

Follows the DKRescue post's build of ncurses 6.5; the importer's draft of Chimera's recipe was not used. DKRescue builds a
non-wide library; this adds --enable-widec because every consumer that matters (readline, vim, python curses) links
ncursesw.

## History (newest first)

- 6.6 r6 (2026-12-28): ncurses-cxx has `with_main = true`, so ncurses-devel depends on it. dktest on the test machine
  found /usr/lib/libncurses++w.so (in ncurses-devel) leading nowhere: its target libncurses++w.so.6 is in ncurses-cxx,
  which nothing installed with the headers. Not built.
- 6.6 r5 (2026-12-26): the C++ binding (libncurses++w, cursesapp.h ...), shared too (--with-cxx-shared), in ncurses-cxx so
  that ncurses-libs does not pull in libc++. It had been off since it once linked without libc++; a test build of 6.6
  with clang++ links libc++.so.1, libc++abi.so.1 and libunwind.so.1.
- r3 (2026-11-30): panel.pc, menu.pc and form.pc, like ncurses.pc: configure scripts ask for the plain names (nwipe).
- r2 (2026-11-29): libncurses.a, libcurses.a and libtinfo.a (linker scripts for libncursesw), so static links find the
  names the .so scripts give.
