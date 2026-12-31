# binaryen

Binaryen: WebAssembly optimizer and compiler toolchain library (wasm-opt, wasm-metadce, ...), the version
Emscripten 6.0.3 expects (129). Ported from Chimera's user/binaryen. GTest tests need submodules the archive
lacks: not built. The static library is a second build (BUILD_SHARED_LIBS=OFF, no tools).

- 2026-12-25: 129 -> 134 (upstream patch release; the pre-rebuild update batch). Not built.
- 2026-12-31: r2. 134 built without binaryen-static: its CMakeLists no longer has BUILD_STATIC_LIB (the library is
  static or shared by BUILD_SHARED_LIBS, default on), so the "static" second build made and installed libbinaryen.so
  again. It passes -DBUILD_SHARED_LIBS=OFF now, and install checks libbinaryen.a is there. Found by `dkbuild check
  --repo`: the old binaryen-static-129 was left in repo/, pinned to binaryen-devel=129-r1.
- Open (the maintainer's call): Emscripten 6.0.3 expects binaryen 129 (EXPECTED_BINARYEN_VERSION; 129 or 130 pass,
  others warn "unexpected binaryen version"), and this note said 129 for that reason; the update batch took 134.
  Going back to 129 needs the 134 packages out of repo/ (apk always takes the newest).
