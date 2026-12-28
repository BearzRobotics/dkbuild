# libdwarf

libdwarf: DWARF debug information reader. Wanted by cpptrace (stack traces with line numbers), which Ladybird uses; 2.3.3 is Ladybird's pin.

## History (newest first)

- 2.3.3 r3 (2026-12-28): the headers are installed in /usr/include/libdwarf (CMAKE_INSTALL_INCLUDEDIR, and libdwarf.pc's
  includedir by sed). In /usr/include, libdwarf-devel's dwarf.h was elfutils-devel's file too, so apk would not install
  both (test machine). cpptrace, the one recipe that builds against it, takes the include directory from the
  libdwarf::dwarf target. Not built.
- r2 (2026-12-06): libdwarf.a was not position independent despite PIC_ALWAYS: upstream sets the property to a generator
  expression, which CMake does not evaluate there (cpptrace's link failed on it). setup writes the plain value.
