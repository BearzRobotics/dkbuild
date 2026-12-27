# rust-nightly

The Rust nightly of 2026-11-14 (1.102.0-nightly, 5f4effd57), repackaged from upstream's x86_64-unknown-linux-musl
components, for ONE purpose: building Bun. Bun 1.5.0 pins exactly this nightly (rust-toolchain.toml,
`channel = "nightly-2026-11-14"`), builds with -Zbuild-std, and its crates use unstable library features the stable
rust 1.99.1 of this tree does not have: checked 2026-12-21 against the 1.99.1 source, `#![feature(allocator_ext)]`
(src/bun_core/lib.rs, src/jsc/lib.rs) names no feature there, so rustc stops with E0635 even with RUSTC_BOOTSTRAP=1.
A nightly is a pre-release: this is the maintainer's opt-in for a build tool (2026-12-21: "lets try to build it
ourselves"), not a package for images. It installs under /usr/lib/rust-nightly, never conflicts with `rust` or
`rust-bootstrap`, and nothing depends on it at run time. Same shape as rust-bootstrap (upstream's prebuilt
toolchain, a seed), not built from source: a nightly source build would need the stage0 compilers of its own date
and the tree's 11 patches for 1.99.1 (they were not tried against this source).
Components: rustc, cargo, rust-std (musl), rust-src (-Zbuild-std rebuilds std from it). rust-src ships no crates:
std's registry dependencies (library/Cargo.lock) are taken from the vendor/ directory of upstream's source tarball
of the same nightly (rustc-nightly-src.tar.xz, not unpacked here as a whole) and kept in
/usr/lib/rust-nightly/lib/rustlib/std-vendor/<crate>-<version>, each with its .cargo-checksum.json, so that an
offline build can link them into its own vendor/ directory (see packages/b/bun). The install step fails if one is
missing.
As rust-bootstrap: rustc loads libgcc_s.so.1 for unwinding; here that is a link to LLVM's libunwind, placed in the
toolchain's own lib/, which rustc finds through its $ORIGIN/../lib run path.

## History

Newest first.

- 2026-12-27: moved from wip/queue to packages/ with bun (for rscode). The notes moved out of package.toml.
