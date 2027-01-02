# faust

Faust (GRAME): a functional language for real-time audio signal processing, and its compiler, which turns a `.dsp`
program into C++, C, Rust, LLVM IR, WebAssembly, Cmajor, JAX, VHDL and more. The package has:

- `faust`, the compiler, with every backend upstream's `all` configuration has, the LLVM one included;
- `libfaust` (shared `libfaust.so.2` and static `libfaust.a`): the compiler as a library, with the LLVM JIT
  (`llvm-dsp.h`, `llvm-dsp-c.h`) and the interpreter; mephisto-lv2 compiles Faust code inside an LV2 plugin with it;
- `libOSCFaust`, `libHTTPDFaust` (control of a Faust program over OSC and HTTP, libmicrohttpd) and `libfaustmachine`
  (the interpreter backend), shared and static;
- the Faust libraries (`/usr/share/faust/*.lib`, stdfaust.lib and the rest: the faustlibraries submodule, in the
  release tarball), the architecture files (`/usr/share/faust/*.cpp`, `/usr/include/faust/`), the `faust2*` scripts
  (faust2lv2, faust2jack, faust2clap, ...), sound2faust/sound2file, examples, the man page.

Needed by kpp (its plugins are compiled from Faust at build time with faust's lv2.cpp/ladspa.cpp architectures) and
mephisto-lv2 (libfaust with LLVM). lamb does not need it (its Faust output is in its tarball).

## Source

Release 2.95.5 (2026-11-28, the latest; GitHub grame-cncm/faust, release asset `faust-2.95.5.tar.gz`), which carries
the `libraries` and `tools/faust2ck` submodules, unlike the tag archive. The two CLAP submodules (`external/clap-sdk`,
`external/clap-helpers`) are empty in it; they are sources of their own, at the commits the tag records
(clap 69a6925, clap-helpers 58ab81b), so that faust2clap works on an installed system (upstream installs their headers
in `/usr/share/faust/clap/include` when they are present, and otherwise needs `--clap-sdk`). The other submodules are
for Android/Max/mesh2faust/developer lint and are not used by this build.

What the build would fetch: nothing. `updatesubmodules` and `build/gitversion.cmake` run git only in a git checkout
(the version header says "unknown" here); node-matcher-plugin is only for NONDETERMINISM_LINT. The WebAssembly
library targets need emscripten and are not configured.

## LLVM

The system LLVM (llvm 23.1.8, `llvm-devel`), through `/usr/bin/llvm-config`, linked as the shared `libLLVM.so`
(`LINK_LLVM_STATIC=OFF`), as Arch does. Faust 2.95.5 supports LLVM up to 23 (its own LLVM 23.1.3 builds, and the
`LLVM_VERSION_MAJOR >= 21/22` cases in compiler/generator/llvm). llvm22 was looked at (python-llvmlite links it) but
is the wrong one here: it is static-only, in a private prefix, for build-time users only; linking it into `faust`,
`libfaust.so` and every plugin that uses libfaust would duplicate ~100 MB each, and libfaust's JIT must agree with
the LLVM that loads beside it in hosts (Mesa's llvmpipe uses the system libLLVM; upstream's issue #1410). When LLVM
is updated, faust is rebuilt with it (its libLLVM soname changes).

`LLVM_FORBID_ASSERTIONS=ON`: upstream's check that the LLVM was not built with assertions (ours is not).

`INCLUDE_LLVM_STATIC_IN_ARCHIVE=OFF`: upstream would merge every LLVM static library into a `libfaustwithllvm.a`
next to `libfaust.a`. That archive is a copy of llvm-static's contents; it is not made. `libfaust.a` is shipped
(static users link `-lfaust` with LLVM's own libraries, `llvm-config --libs`), and `faust-config` is upstream's
generic one.

## Decisions

- Backends and targets: upstream's `build/backends/all.cmake` and `build/targets/all.cmake`, as Arch (static
  libraries kept on here, Arch turns them off).
- The build directory is `fb/`, since the source's `build/` is the CMake project.
- sound2faust and sound2file are built with their own Makefile (upstream's CMake only installs them if they exist at
  configure time; Arch does the same). Our CXXFLAGS are passed in `CXX`, since that Makefile uses only LDFLAGS.
- The architecture headers (`/usr/include/faust`) stay in the main package, not in `-devel`: the compiler searches
  `/usr/include` for them at run time (global.cpp's architecture directories) and the faust2* scripts compile
  against them. `faust-devel` has the unversioned `.so` links and depends on faust.
- rundeps: bash (the faust2* scripts are `#!/bin/bash`). The scripts call many optional tools (JACK, Qt, LV2 headers,
  Csound, Pd, SuperCollider, Rust, Android SDK, ...); those are not dependencies (as Arch's optdepends).
- Editor syntax files for Kate (KSyntaxHighlighting), nano and Vim are installed where those editors read them.
- musl: `compiler/errors/exception.hh` includes `<execinfo.h>` only under `__GLIBC__`/`__APPLE__` (no change needed).

## Checked without a build (2027-01-02)

`clang++ -std=c++17 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of the LLVM backend
(`compiler/generator/llvm/llvm_code_container.cpp`, `llvm_dsp_aux.cpp`, `llvm_dynamic_dsp_aux.cpp`) against the
host's LLVM 23.1.8 headers, with `-DLLVM_230`: no errors. Not checked: the rest of the compiler, linking, running.

## Tests

Upstream's suites (tests/) need reference outputs, a C++ toolchain matrix and Python tooling; the check runs the built
compiler on two examples into C++, C and LLVM IR instead. test.toml does the same on an installed system.

## Licences

- Compiler and libfaust: LGPL-2.1-or-later (COPYING.txt).
- Faust libraries: mostly LGPL-2.1-or-later with the Faust exception (generated code may be used under any licence),
  some MIT, the STK-derived parts under the STK 4.3 licence (MIT-like; libraries/licenses/stk-4.3.0.md).
- Architecture files: mostly LGPL/GPL-3.0-or-later with the Faust architecture exception; some MIT.
- clap, clap-helpers: MIT.

## History (newest first)

- 2.95.5 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
