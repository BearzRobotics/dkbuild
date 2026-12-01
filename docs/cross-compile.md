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
- **One package needs something on one architecture**: in that package's recipe, the same package.toml. A script can
  use `$arch`, `archs` limits where it is built, and for what a script cannot say there are tables:

      release = 3
      [arch.x86_64]
      builddeps = ["nasm"]
      [arch.aarch64]
      release_extra = 1          # aarch64 builds r4; x86_64 stays at r3
      patches = ["neon.patch"]

  The table's lists are added to the recipe's: hostdeps, builddeps, checkdeps, rundeps, patches, options;
  `environment` is appended. No key replaces or removes. In a cross build a table is the target's.

  What a change touches: an architecture's hash covers package.toml without the other architectures' tables, and the
  patches except those only other tables list. So a table edit or its own patch is that architecture's alone, and
  `release_extra` is how its release is raised for it (never lower or remove it). A change to anything shared (a
  top-level key, a script, a shared patch, anything in files/ or scripts/) is every architecture's. Put a table after
  the top-level keys; comment lines right above its header belong to it.

  **Open, before the first second-architecture build:** an automatic bump (a rebuild whose output differs) raises the
  file's top-level `release`, which every architecture sees: a bump made by one would ask the others to build again.
  It has to raise only the number of the architecture that built.

## Rule for every step

x86_64 build hashes (recipe, script) do not change.

## Steps

1. **Done on this branch:** host and target profiles kept apart; `--arch`; `archs` enforced; cross builds refused
   with a message before anything is locked or written. 135 unit tests pass. Not shown: that no hash changed on the
   real tree (compare `dkbuild outdated` and the script hashes in repo records before merging).
2. **Done on this branch:** per-architecture tables and `release_extra` (above), with tests over real recipe files:
   140 unit tests pass. The automatic bump keeps release_extra right but still writes the top-level number (open,
   above).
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
