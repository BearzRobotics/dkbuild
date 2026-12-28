# freebasic

FreeBASIC: a BASIC compiler (QuickBASIC-compatible dialect plus modern
features), with its runtime, graphics library (X11 and OpenGL) and headers.

FreeBASIC's gcc backend turns BASIC into C, compiles it with gcc, assembles
with as and links with ld, taking crtbegin.o and libgcc from gcc. Ported to
FenrirOS's LLVM toolchain instead of requiring GCC:
- its tool names become cc (clang), fbc-as (files/fbc-as: clang's integrated
  assembler behind GNU as's options, so it always reads what clang writes)
  and ld (LLD), and the dynamic linker musl's (setup: sed on fbc.bas, each
  change checked);
- crtbegin*.o, crtend*.o, libgcc.a and libgcc_eh.a in FreeBASIC's own lib
  directory, which fbc searches before asking the compiler, are links to
  compiler-rt's and LLVM libunwind's (found through cc at build time).
The build: the bootstrap fbc (the compiler shipped as C) is built with
clang, then compiles the patched compiler, told GCC=cc, AS=fbc-as and musl's
loader. ncurses: fbc links -ltinfo, which ncurses provides (a linker script
to the wide library).

## History (newest first)

- 1.10.1 r5 (2026-12-28): crtbegin.o, crtbeginS.o, crtend.o and crtendS.o in /usr/lib/freebasic/linux-* (and in the
  bootstrap's lib directory) link to compiler-rt's clang_rt.crtbegin-ARCH.o and clang_rt.crtend-ARCH.o: compiler-rt has
  no files of gcc's names, so the links led nowhere (dktest on the test machine). Not built.
