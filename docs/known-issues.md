# Known issues and ideas (dkbuild)

Written 2026-12-05. Bugs found while working that are not fixed yet, and ideas. Fixed ones are in the commit history, not here.

## Bugs

### `dkbuild check` rejects image files

`dkbuild check images/dkde-devel.toml` (any file ending in `.toml` named on the command line) is parsed with the recipe parser (`src/main.zig`,
`recipe.parse`), so every image file fails with `unknown key 'hostname'` (and would for `packages`, `output` ...). The images themselves build
fine: `dkbuild image` uses the image parser (`src/image.zig`), which knows these keys. Fix: in `check`, send files under `images/`, or files
without `version` and with `output`, to `image.parse`; report the image's problems the same way. Seen 2026-12-05.

### `bootstrap-root` failed without a message when `work` or `rootfs` is a link

`createDirPath` refuses a link where it expects a directory, and `bootstrapRoot` returned `error.BadImage` silently. Fixed 2026-12-05 (`ensureDir` in
`src/bootstrap.zig`). Listed so the same pattern is looked for in the other `createDirPath` calls on `work/`, `out/` and `rootfs/`, which are links
in a checkout whose data is on another disk.

### libc++ modules path (toolchain)

clang reports `libc++.modules.json` as `/lib/libc++.modules.json`; its relative `../share/libc++/v1` then resolves to `/share`. Fixed in `llvm` r12
(absolute paths). The per-recipe `-DCMAKE_CXX_STDLIB_MODULES_JSON=/usr/lib/libc++.modules.json` flags (openal-soft, poppler-qt6, python-pikepdf,
kpkpass, hyprland) can be removed once the wave has finished.

### dkconsole 0.3.1 crashes at start

`docs/bug-data/2026-12-03-dkconsole-segfault/`. The ISOs ship it installed but unused (agetty on every console).

## Ideas

### Push packages to a world that is already running

Today the world computes its plan at the start. What already works: it reads each recipe again just before it builds that package, so an edit to a
recipe that has not been built yet in the run is used (seen 2026-12-05: fixed recipes were built in the same run). What does not: a package that
is new, or one that failed earlier in the run, is not added; it waits for the next run. Only one dkbuild can hold the tree lock, so a second
`dkbuild pkg` cannot run beside the world.

A design that avoids a second process: `dkbuild enqueue NAME...` writes names into `work/queue/` (one file each); the scheduler looks in that
directory whenever it picks the next package, adds the named packages and their missing dependencies to its plan, and removes the files. The
command needs no lock, only the directory. A retry list for the packages that failed earlier in the run (`dkbuild enqueue --failed`) would use the
same path. Not started; the scheduler (`src/sched.zig`) and the plan in `src/build.zig` are where it would go.

### Haskell builds need a vendored Hackage snapshot

pandoc, hledger and git-annex stop with "--offline was specified, hence refusing to download the package". Like the Cargo, Zig and Maven
snapshots, they need a pinned and vendored set of Hackage packages (`cache/hackage` and `cache/hackagedeps` exist; the recipes do not use
them yet).
