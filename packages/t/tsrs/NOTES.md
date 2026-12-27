# tsrs

tsrs (oxc-project) is a Rust port of the TypeScript 7 type checker (`tsgo`) with its language server. rscode runs it
for TypeScript and JavaScript; its packager downloads upstream's prebuilt `@tsrs/linux-x64-gnu` (a glibc binary) from
npm, and the rscode recipe takes this package instead.

- Built as upstream builds its npm binaries (npm/build.mjs): `cargo build --release -p tsrs_cli --features noembed`,
  with crates/tsrs_vfs/libs/lib.*.d.ts beside the binary in /usr/lib/tsrs, where it reads them.
- rust-toolchain.toml names the Rust it is released with (1.101.0 for 7.1.0); the tree's `rust` must be at least that.

## History

Newest first.

- 2026-12-27: 7.1.0, written for rscode; not built.
