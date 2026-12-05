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

- Found by the bug hunt of 2026-12-05 and not fixed yet (all low risk; `releaseValue` and `archView` now skip single-line strings, `inputs.scanQuotes`, and `repoItems` counts subpackage files, fixed 2026-12-05): `out/<name>` or `work/image-<name>` as a link is renamed as a link by `dkbuild image`; `-doc` packages from `docs = true` ignore `unwanted`; a `/usr/lib/<dir>/lib.so` DT_NEEDED path becomes an unsatisfiable `so:` dependency;
  `tests/iso-install.py` counts a first-boot run as complete after any one `CHECK` line; `tests/locks.sh` does not verify its `sed`; `tests/prune.sh` `chmod 000` proves nothing as root.

### Reproducibility: fixes made, verification waits for builds (2026-12-05)

Fixed 2026-12-01 (664689d0) and built since: emacs and emacs-nox (`setarch -R`: the .pdmp and one .eln varied with the address layout), firefox r7 (`MOZ_BUILD_DATE` from
`SOURCE_DATE_EPOCH`: build id in application.ini, libxul, omni.ja), qt6-qtdeclarative r12 (`QT_HASH_SEED=0`: qmlcachegen's order, and with it the SBOM files of qttools and qtwayland).
Comparing two releases in `repo/` proves nothing (the compiler or a library changed in between: emacs r8 and r9 differ in 1556 files, almost all .eln made by a newer gcc; the
native-lisp directory hash `31.1-b8bbc7c2` is the same in both, which is good). The proof is the same recipe built twice: `contrib/repro-check.sh NAME...` builds each in a
throwaway tree (`tests/stage2-try.sh` with `DKTRY_FLAGS=""`, stage 1) and compares every file of every package with `repo/` (`contrib/pkgcmp.py`). Run it for
`firefox emacs emacs-nox qt6-qtdeclarative qt6-qttools qt6-qtwayland` right after a build of them, when nothing they build against has changed since. The clean rebuild's own
"came out different" check will find the rest.

### Stage 2 pre-sweep (2026-12-05, `contrib/stage2-simulate.sh`)

`contrib/stage2-simulate.sh [NAME...]` runs `apk add --simulate` of each recipe's hostdeps, builddeps (and checkdeps when its check runs) in `rootfs/stage2` against
`repo/`, building nothing; details in `work/stage2-simulate.txt`. It finds dependencies that are not in the repository and names nobody provides; a FORGOTTEN
dependency needs the build (`dkbuild pkg --stage2`, `tests/stage2-try.sh`). First run: 3206 recipes, 422 not installable. 354 of the 362 names behind that
are packages whose recipe exists but are not built in `repo/` yet (the world is stopped): they clear with the wave. The other 8, handled:
- `clang` (comcom64, dj64dev, dosemu2, fdpp, grype, naabu, pve-rs) is `llvm`, `wayland-scanner` (godot, pcsx2) is `wayland`: recipes fixed, release bumped.
- `NAME-bootstrap` (freetype, glib, util-linux: the cycle breakers in glib, cairo, harfbuzz, fontconfig, freetype, python) is not a package; `--stage2` now leaves those
  names out of the `apk add`. A build that really needs the seed fails, and the failure shows what.
- `pc:sdl2`, `so:libpoppler.so.163`, `rustc-dev`: stale or unbuilt packages (sdl2 and the new rust are not in `repo/`); they should clear with the wave.
Left for the real stage 2 builds: what a recipe forgot to declare, `selfhost` recipes (still refused in stage 2), and the -bootstrap seeds.

## Ideas

### Push packages to a world that is already running (done 2026-12-05, see "How to use it")

Today the world computes its whole plan at the start (`src/main.zig`: the recipes, their hashes, which packages are certain, which are decided later
in `src/sched.zig`). A recipe edited, bumped or added while the run is going is NOT used by that run: on 2026-12-05 every fixed recipe that
built in the run was one edited before it started, and the ones fixed afterwards (r2 fixes for podofo, dtc, claws-mail, python-httpx2 ...) were
built as their old r1 and failed again. (An earlier note here said the opposite; it was wrong.) Only one dkbuild can hold the tree lock, so a
second `dkbuild pkg` cannot run beside the world.

Design chosen 2026-12-05 (the scheduler's arrays stay fixed, so nothing in it is made dynamic): `dkbuild enqueue [NAME...]` writes one file per name into
`work/queue/` (written under a temporary name and renamed, so a half-written file is never read); with no name it asks for a new plan only
(to pick up edited recipes). `sched.run` gets an `interrupt` hook, asked before each start: when the queue directory has entries it starts nothing
new, lets the running builds end, and returns "interrupted". `main` then removes the queue files, releases the tree lock, builds the queued
names first (`dkbuild pkg NAME...` with the same -j and -P), and starts `dkbuild world ...` again, which makes a new plan from the recipes as they
are now (what is built is quickly seen as up to date). The command needs no lock, only the directory. A retry list for the packages that failed earlier in the run (`dkbuild enqueue --failed`) would use the
same path. Not started; the scheduler (`src/sched.zig`) and the plan in `src/build.zig` are where it would go.

### Haskell builds need a vendored Hackage snapshot

pandoc, hledger and git-annex stop with "--offline was specified, hence refusing to download the package". Like the Cargo, Zig and Maven
snapshots, they need a pinned and vendored set of Hackage packages (`cache/hackage` and `cache/hackagedeps` exist; the recipes do not use
them yet).

### How to use the queue (`dkbuild enqueue`)

While a `pkg` or `world` runs (it holds the tree lock, so nothing else can build), from another terminal:

    dkbuild enqueue NAME...     # build these next; the run then starts again with a new plan
    dkbuild enqueue             # no name: only make a new plan (picks up recipes you edited or bumped since the run began)

The run notices within about two seconds, starts nothing new, lets the running builds end, builds the queued names with `dkbuild pkg` (same -j, -P and
flags), and starts the same command again; what is built is seen as up to date. Tested 2026-12-05: unit tests for the queue directory, and an idle
`pkg` that was interrupted, built the queued name (an unknown one: "not in the tree") and started again. Not yet tested under a long real build
(the watcher thread that wakes the scheduler). A queued name that fails to build does not stop the world from starting again. Edit a recipe and bump
its release before enqueuing it: an edit without a bump stops the new plan, as for any run.
