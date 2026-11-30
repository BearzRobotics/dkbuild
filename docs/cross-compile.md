# Other architectures: plan and state

Started 2026-11-29. aarch64 (a Raspberry Pi 5) is the second architecture; nothing in the design may be written for
those two only (riscv64 has a profile already).

## What the user decided

- One recipe tree for every architecture. No second packages folder.
- dkbuild should be able to cross-compile everything. A native machine building for itself is still the better check,
  and emulation (qemu-user) is the way around what will not cross.
- The ARM system needs everything through base-devel.

## Where a setting goes

- **True for the whole architecture** (triple, baseline CPU, Zig target, kernel ARCH): `profiles/<arch>.toml`.
  x86_64 has one like every other architecture; it is not a built-in default.
- **One package needs something on one architecture**: in that package's recipe. Today a script can use `$arch`, and
  `archs` limits where it is built. Proposed (step 2), for what a script cannot say:

      [arch.x86_64]
      builddeps = ["nasm"]
      [arch.aarch64]
      patches = ["neon.patch"]

  The table's lists are added to the recipe's: hostdeps, builddeps, checkdeps, rundeps, patches, options;
  `environment` is appended to the recipe's. No key replaces or removes.

  To solve with it: a recipe's own hash covers the whole package.toml, so adding an aarch64 table would ask for a new
  release on x86_64 too. The hash has to cover what the target architecture sees, **without changing the hash of any
  recipe that has no such table** (or merging this rebuilds everything).

## Rule for every step

x86_64 build hashes (recipe, script) do not change.

## Steps

1. **Done on this branch:** host and target profiles kept apart; `--arch`; `archs` enforced; cross builds refused
   with a message before anything is locked or written. 135 unit tests pass. Not shown: that no hash changed on the
   real tree (compare `dkbuild outdated` and the script hashes in repo records before merging).
2. Per-architecture recipe tables (above).
3. Two roots (SPEC 6.2): the build root for the host, /sysroot for the target. hostdeps from repo/<host>, builddeps
   from repo/<target> (`apk --root /sysroot --arch`), cross files written into the root, checks skipped (as Chimera's
   cbuild does: its Usage.md, "Cross Compiling"), a package's records and logs per target.
   Open: how a recipe names a tool needed on both sides; the target's compiler-rt, libunwind, libc++ and musl in the
   sysroot before llvm has been built for the target.
4. Emulated builds for `!cross` recipes (SPEC 6.3): a build root of the target architecture run through qemu-user and
   binfmt_misc. The development PC has qemu-aarch64 registered with the F flag. `dkbuild doctor` should check this.
5. The first aarch64 base: cross-build the set up to base-devel and what dkbuild's own build roots need; then rebuild
   it natively on the Pi, and make a clean base from that. (The x86_64 second pass, a base from the new repo only,
   comes before this: it is the same bootstrap work without a second architecture.)
6. Raspberry Pi boot images: firmware, device trees, kernel (mainline or Raspberry Pi's: to be checked per board),
   an SD card or SSD image. The PC ISOs do not cover this.

## Not checked

- Whether Chimera dropped or rebuilt its riscv64 port because of cross-build quality: not confirmed.
- Nothing here has built a single package for a second architecture.
