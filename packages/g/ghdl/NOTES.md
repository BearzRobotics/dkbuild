# ghdl

GHDL: VHDL simulator and synthesis front end (VHDL-87 to VHDL-2019), with
libghdl (for language servers and pyGHDL) and synthesis (ghdl --synth, and
the Yosys plugin's base). Written in Ada: built with GCC's GNAT (gcc, in
/usr/lib/gcc16), the mcode backend (generates x86_64 code in memory; no
LLVM or GCC sources needed). Programs link GNAT's runtime from
/usr/lib/gcc16/lib (rpath).

noscan: ghdl and libghdl link GCC 16's runtime, private to /usr/lib/gcc16: no package provides those names, so the
dependencies on gcc and gcc-ada are written out instead.

## History (newest first)

- 6.0.0 r8 (2026-12-28): libghdl's rpath names GCC's adalib directory too (patchelf --add-rpath after install): it links
  libgnat-16.so, which is there, and did not load on the test machine ("Error loading shared library libgnat-16.so ...
  needed by /usr/lib/libghdl-6_0_0.so"). patchelf is a build tool now. Not built.
