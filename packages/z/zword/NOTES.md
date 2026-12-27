# zword

A reverse engineering engine meant to be driven by AI agents: it loads binaries and firmware (ELF, PE,
Mach-O, WebAssembly and more), disassembles, decompiles to pseudocode and cross-references, and ties
each answer to the bytes it came from. `zword` is the command line; `zword-mcp` is the same engine as
an MCP server (stdio or streamable HTTP) for agents.

## Build

- Rust 1.98 or newer (`rust-version`); upstream's rust-toolchain.toml pins 1.98.1, which is only
  rustup's choice: the build uses the system `rust`.
- Only crates.io dependencies (no git sources) and no C code in the default build, so `cargodeps`
  vendors everything. Upstream documents a musl build itself (docs/install.md).
- The `dist` profile, as upstream's release workflow uses (fat LTO, one codegen unit, stripped).
- Only `zword` and `zword-mcp` are built, as upstream's install instructions do. Not packaged:
  `zword-bench`, `zword-protogen` and `zword-release` (developer tools) and `zword-capsule` (a
  prototype).
- Not enabled: the `mimalloc` feature (off upstream; more memory for less CPU) and `bench-switches`
  (benchmark-only).

## Not packaged yet

The desktop client, `gui/` (zword-gui, egui), is a separate Cargo project with its own Cargo.lock.
Upstream calls it a preview and releases it for Windows only. It would be its own recipe
(`cargolock=gui` with its lock file in files/).

## History

Newest first.

- 2026-12-27: new, 0.2.6 (the user asked for sai2fast/zword). Not built.
