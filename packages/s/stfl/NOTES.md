# stfl

STFL: Structured Terminal Forms Language/Library, needed by newsboat. The
original (clifford.at) is gone from its server; this is Newsboat's fork,
which its README points to (version 0.24 plus fixes, snapshot of the master
branch, 2024-12-24; it has no tags or releases).
The Makefile hardcodes `CC = gcc -pthread` and its flags with `+=`: both are
set on the make command line instead (CFLAGS gets the include path,
_GNU_SOURCE and -fPIC the Makefile would add). The shared and the static
library are both built and installed by its install target.
The Perl, Python and Ruby (SWIG) bindings are not built: the Makefile only
enables them when `swig` is found, and swig is deliberately not a build
dependency here: the Python one is for Python 2, and nothing in the tree uses
the others.

## History (newest first)

- 0.24 r4 (2026-12-28): the soname link /usr/lib/libstfl.so.0 is installed (the Makefile makes only libstfl.so.0.24 and
  libstfl.so): newsboat and podboat did not start on the test machine ("Error loading shared library libstfl.so.0"). Not
  built.
- r3: -DNCURSES_WIDECHAR=1: ncurses' header declares the wide-character calls (mvwaddnwstr, wget_wch, ...) only when that is set or
  _XOPEN_SOURCE_EXTENDED is ("call to undeclared function 'mvwaddnwstr'"); this ncurses is the wide one, as r2's comment says.
