# rust

Rust built from source, against llvm22 (rustc's bootstrap wants LLVM
>= 21; the tree's LLVM is 23, which Rust is not tested with, and llvm22 is
already here for zig). Adapted from Chimera Linux's main/rust (BSD-2-Clause,
Copyright (c) Chimera Linux contributors): 11 of its 16 patches, the ones
that do not need Chimera's own targets or cross builds (patches/, each
applies in order to the source).

Self-hosted (`selfhost`): the first build runs on rust-bootstrap (upstream's
prebuilt toolchain, stage0deps); every later one on the previous `rust`
package. Nothing else is downloaded: the source tarball has its crates in
vendor/ and the build runs offline (locked-deps, vendor).

What changes against the prebuilt rust this replaces:
 - the compiler and tools are linked dynamically to musl and libunwind
   (crt-static = false for the host), as proc macros require; programs built
   with it still default to upstream's static musl (crt-static) as before;
 - LLVM (llvm22) is linked into librustc_driver statically, so a new LLVM
   in the tree never breaks rustc;
 - rust-lld is not built: the system lld links (patch 0012);
 - wasm32-unknown-unknown is built here (rust-wasm). The WASI targets need
   a wasi-libc package that does not exist yet.
rustc-dev (the compiler's rlibs, for rustc_private: Chromium's crubit) is part
of this package, as in Chimera; `rustc-dev` is an empty group that depends on
it so recipes can keep asking for that name.

## Notes

- `replaces = ["rust-libs"]`: rust-libs, up to 1.99.1-r7, held only the link /usr/lib/librustc_driver-*.so, which is
  back in rust (SPEC 5.7); a system that has it can still upgrade.
- **Updating.** rustc N is built with rustc N-1 (`compiler_version` in the source's src/stage0). setup takes the
  previous `rust` (selfhost) when it is that version, and otherwise rust-bootstrap (upstream's prebuilt musl toolchain,
  a hostdep since 2026-12-27); with neither it stops and says which version rust-bootstrap needs. `change-id` in
  bootstrap.toml is the newest id in that version's src/bootstrap/src/utils/change_tracker.rs. Rust need not be
  updated every six weeks: the Rust packages rebuild once per update, however far it jumps. There are two ways to
  jump (discussed with the user, 2026-12-27); **the bootstrap way is the one used**:
  - **The bootstrap way (used).** Set rust-bootstrap to N-1 (its musl tarball and the .sha256 beside it on
    static.rust-lang.org), then rust to N. One build of rust, whatever the gap. The cost: one more upstream binary
    is trusted per jump, the same kind the very first rust build here was made with.
  - **The step-by-step way.** Queue rust at each version in turn (N-k+1, ..., N); every build finds the previous
    `rust` at N-1 and uses it, so rust-bootstrap is never used after the first build. One full rust build
    (2-3 hours here) per version. `pkg` builds only what is named and what it needs, not what depends on it, so the
    Rust packages rebuild once, in the next world pass after the last step, provided the steps go through the
    queue back to back and no world plans in between (it would rebuild them against an intermediate rust).
  Both work with this recipe as it is: setup only asks that one of the two compilers is N-1.

## History

Newest first.

- 2026-12-27: r1 first build failed in rustc_target (E0425): Chimera's 1.100.1 patch 0002 also deletes
  crt_objects::pre_musl_self_contained and post_musl_self_contained, which upstream's base/linux_musl.rs still
  calls. Ours is not self-contained (link_self_contained = False), so those lists are unused: the setup sed
  drops the two lines and the crt_objects import.
- 2026-12-27: 1.99.1 -> 1.101.0 (the user: rscode needs Rust >= 1.100). Built with rust-bootstrap 1.100.1, not
  through a 1.100 package: setup picks the compiler src/stage0 names (see Updating). LLVM: 1.101 needs LLVM >= 22
  (check_llvm_version), so llvm22 stays. The notes moved out of package.toml.
