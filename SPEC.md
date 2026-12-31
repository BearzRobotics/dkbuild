# dkbuild — Specification

> **Name.** `dkbuild` is the final name.

Status: **Living document, last audited 2026-11-25** against the code in
`src/`, the recipe tree and the tests. Anything marked **OPEN** is an undecided
question: resolve it here before writing code that depends on it. Anything
marked **Planned, not implemented** is a design that has no code yet; the text
next to it says what exists instead.

---

## 1. Vision

The package builder for **FenrirOS**, a general-purpose operating system, in the spirit of Chimera
Linux's `cbuild`, written in Zig, with recipes in TOML whose fields follow
Solus's `package.yml` and Chimera's templates. It turns a tree of recipes into signed **apk**
packages and repositories, and turns a list of packages into a bootable
system image.

DKRescue was a one-off, hand-rolled distribution built for a specific task.
FenrirOS is not: it's meant to be installed, upgraded and extended. dkbuild
replaces the by-hand build of DKRescue with reproducible recipes, and DKRescue's
build notes are the starting point for them, not part of FenrirOS. Every
lesson from that build
(`LLVM=1`, `--undefined-version`, the musl patches, Meson's
`--wrap-mode=nodownload`) is written down once, in a recipe or a macro,
instead of being repeated in every build block.

Three things make it trustworthy, and this spec exists to enforce them:

1. **Every build runs in a clean, isolated root** that holds only the
   recipe's declared dependencies, with no network. A forgotten dependency
   fails the build instead of working by accident. (The dependency half is
   **Planned, not implemented:** today's stage 1 builds on the DKRescue root,
   7.3. The sandbox and the lack of network are implemented.)
2. **Every source is checksummed** in its recipe.
3. **Packages are apk packages,** installed by apk-tools, the package
   manager Chimera Linux uses, so installed systems can be upgraded and
   changed with a mature tool.

## 2. Goals and non-goals

### Goals (v1)

- Build packages from TOML recipes, in dependency order, each in a clean
  sandbox.
- Produce apk v3 packages and signed repository indexes with apk-tools.
- **Several architectures:** `x86_64` first, then `aarch64` and `riscv64`,
  by cross-compiling with LLVM from an `x86_64` host (6). **Planned, not
  implemented:** today everything is built and tested for `x86_64` only; the
  `aarch64` and `riscv64` profiles exist and nothing more (6).
- Build FenrirOS's whole system from recipes, including the LLVM toolchain,
  dinit and its services, dkde and the desktop stack, and dklilo.
- Assemble a root filesystem from packages, and from it the live ISO (8).
- Run on an 8 GB laptop: job limits per build and per recipe.

### Non-goals (v1)

- A package manager of our own. apk-tools is the package manager.
- Building with GCC by default. The toolchain is LLVM/Clang, as everywhere in FenrirOS; GCC is an explicit opt-in per recipe (`options = ["gcc"]`, section 3). GCC itself is also a package (`gcc` 15, installed in `/usr/lib/gcc16`, with GCC cross suites for bare-metal targets), so users can install it.
- Building directly from other distributions' recipe formats. They are
  **converted** to our TOML first (5.9); the build only ever sees TOML.
- A binary cache server. Repositories are plain directories, served by any
  web server if wanted.

## 3. Constraints

The FenrirOS constraints (carried over from DKRescue's CONSTRAINTS.md) apply to everything built with this tool. In
particular:

- **No GCC or GNU binutils** in any build root, unless a recipe explicitly
  opts in with `options = ["gcc"]`, for the few that need it (GRUB 2, GHDL).
  The option adds `gcc` and `binutils` to the recipe's hostdeps and exports
  GCC from `/usr/lib/gcc16` as CC/CXX/CPP, GNU binutils under their plain names
  first on PATH (`ld` is `ld.bfd`), GCC's flags and an rpath to its runtime
  (profile.zig `gccEnv`); the recipe's `environment` runs after and can change
  any of it. LLVM is the toolchain everywhere else.
- **Verified sources:** a recipe without a checksum for every source does
  not build.
- **Offline builds:** the network is available only in the fetch step,
  never during a build: the sandbox has no network at all. Fetching downloads
  every source, and vendors what a language's package manager would download
  (Zig, Go, Rust, npm, Gradle, NuGet, Ruby, Dart, Haskell and Python
  dependencies, on the host: the `*deps` options of 5.4, stores in 7.4), into
  `cache/` (7.4). Anything an upstream build
  would download for itself (CMake FetchContent, git submodules, prebuilt web
  bundles, toolchains) becomes a pinned, checksummed source of the recipe
  instead (ollama's llama.cpp, Hyprland's glaze). The aim is that `cache/` and
  the stage 0 build image are enough to rebuild the whole distribution with no
  network (8: the source ISO).
- **Baseline CPUs:** each architecture has a baseline (`x86-64`,
  `armv8-a`, `rv64gc`), set by the target profile (6.1), never
  `-march=native`.
- **Static where it matters:** recipes can ask for static linking (5.4), and
  FenrirOS's critical early-boot and recovery programs do (today `bash`,
  `busybox`, `dash` and `which` carry the `static` option, and `dinit` links with
  `-static` in its own recipe). Every library also ships its `-static` archives
  in a `-static` subpackage (5.7).

### 3.1 Host requirements

Until FenrirOS exists, dkbuild runs on **Ubuntu** (24.04 is the reference).
Everything below is checked by `dkbuild doctor`, which prints the missing
pieces and the fix. Nothing in a build needs root.

```sh
sudo apt install ca-certificates curl git tar unzip xz-utils xorriso squashfs-tools util-linux uidmap openssl
```

| Need | Why |
|---|---|
| `curl`, `ca-certificates` | downloading sources (the only step with network) |
| `tar`, `xz-utils`, `unzip` | source tarballs, root tarballs and `.zip` sources |
| `xorriso`, `squashfs-tools` | `bootstrap-root` reads the DKRescue ISO's `rootfs.sfs` |
| `util-linux` (`unshare`) | `bootstrap-root` and `doctor` test user namespaces |
| `uidmap` (`newuidmap`; optional) | `dkbuild image` with users: the sub-ids in `/etc/subuid` and `/etc/subgid` are mapped so files keep their owners (7.1) |
| `openssl` (optional) | creating the repository signing key |
| `git` (optional) | `snapshot:git` and similar sources, and the git bundle of a source disc (8); recipes with `{ git }` sources are not supported (5.3) |
| `python3` | `dkbuild upstream` and the `*-lock` commands (10), and some snapshot scripts (not checked by `doctor`) |
| `go`, `cargo`, `zig`, `patch` | vendoring for `godeps`, `cargodeps` and `zigdeps` at fetch time, with the recipe's patches applied (7.4; not checked by `doctor`) |
| Zig 0.17.1 | building dkbuild itself (`zig build`); not on apt, see the README |
| a Linux kernel 5.11 or newer with user namespaces and overlayfs | the sandbox (7.1) |
| at least 20 GB free and 8 GB of RAM for small sets; far more for the whole tree (`docs/setup-ubuntu.md`) | the unpacked image is 4.2 GB; LLVM needs the RAM |

**Ubuntu 23.10 and later restrict unprivileged user namespaces** with
AppArmor, and the sandbox cannot start until that is relaxed:

```sh
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
echo 'kernel.apparmor_restrict_unprivileged_userns = 0' | sudo tee /etc/sysctl.d/60-dkbuild.conf
```

## 4. Stack

| Layer | Choice | Notes |
|---|---|---|
| Language | **Zig 0.17.1** | Pinned in `build.zig.zon` (`minimum_zig_version`), as in dkde and dklilo. |
| Recipe format | **TOML** (5.1) | `toml-zig` (TOML 1.1, `std.Io`) 0.3.0, pinned by URL and hash in `build.zig.zon`; its copy is committed under `zig-pkg/`. There is no YAML (5.9). |
| Packages | **apk-tools v3** (`apk mkpkg`, `apk mkndx`, `apk add`) | The same tool and package format as Chimera. Pinned to an exact version. |
| Sandbox | **Linux namespaces** (user, mount, PID, network, UTS, IPC) and an overlay root | `src/sandbox.zig`, through the system calls directly. No bubblewrap, no util-linux. |
| Fetching | the host's `curl` | Only in the fetch step (and the `restore` runs of 7). The dependency stores also use the host's tools (7.4). |
| Stripping and ELF scans | **llvm-strip**, and an ELF reader in Zig (`src/scan.zig`) | `llvm-strip` is from the LLVM toolchain already in every build root. |
| Build | `zig build` | |

apk-tools is C. It's built with Clang like everything else, and it's the
one part not written in Zig, because it's already the package manager the
installed systems use.

## 5. Recipes

### 5.1 Format

One directory per package, in the recipe tree, under a directory named by the
package's first character, a letter or a digit (`packages/z/zstd/`,
`packages/0/0ad/`). `dkbuild check` rejects a recipe in the wrong place.
Next to `package.toml` a recipe may have three directories:

- `patches/` holds every patch the recipe applies (`patches`, 5.2).
- `files/` is whatever else the recipe ships or reads: configuration, service
  files, lock files (`python.lock`, `hackage.lock`, `Cargo.lock`). In a build
  it is `/dkbuild/files`, and `$pkgfiles` names it (5.5). The files
  of a recipe without `source` are its whole content (base-files).
- `scripts/` holds the apk install scripts, named after their type
  (`pre-install`, `post-install`, `pre-upgrade`, `post-upgrade`,
  `pre-deinstall`, `post-deinstall`, `trigger`); each is attached to the main
  package (9.4 item 4). `triggers` (5.2) names what runs `trigger`.

All three are inputs of the rebuild decision (7.2).

```
packages/
  z/
    zstd/
      package.toml
  l/
    lvm2/
      package.toml
      patches/
        lvm2-2.03.35-musl_stdio-1.patch
  d/
    dinit/
      package.toml
      files/
        boot
        rcboot.sh
```

`package.toml` is TOML, read with `toml-zig`. Keys not in 5.2 are an error,
not ignored, so a typo can't silently do nothing, and every value must have
the type 5.2 gives it. Two TOML rules matter when writing one:

- **Tables go last.** In TOML every key after a `[table]` header belongs to
  that table, so all top-level keys come first and `[subpackages.*]` tables
  last.
- **Shell steps are multi-line *literal* strings** (`'''`...`'''`). Nothing in them is
  an escape, so `\` line continuations, `$pkgdir` and `%macros` are written
  exactly as the shell sees them. A step can't contain `'''`; one that must
  uses a `"""` string with escapes.

The comment character is `#`. `docs/writing-toml.md` in `toml-zig` is a short
guide to the rest of the syntax.

### 5.2 Fields

| Key | Required | Meaning |
|---|---|---|
| `name` | yes | Package name: lowercase letters, digits, `-`, `+`, `.` |
| `version` | yes | Upstream version (always a string: `"2.03.35"` is not a number) |
| `release` | yes | Recipe revision, an integer starting at 1; reset when `version` changes |
| `summary` | yes | One line |
| `description` | no | Longer text |
| `license` | yes | SPDX expression |
| `homepage` | no | URL |
| `source` | no | Array of inline tables, `{ url, sha256 }` (with the optional `unpack`, `name`) or `{ git, tag \| commit }` (5.3: git entries parse but cannot be fetched yet). Left out, the recipe's own `files/` are everything (base-files); a `meta` package has none |
| `patches` | no | Files in `patches/`, applied in order with `patch -Np1` (a patch already applied, as when it touches a file dkbuild laid, is accepted if it reverses cleanly) |
| `arch` | no | `[arch.<name>]` tables: `hostdeps`, `builddeps`, `checkdeps`, `rundeps`, `patches`, `options` and `environment` added for that architecture only, and `release_extra`, added to `release` for it. An architecture's hash leaves out the others' tables and the patches only they list (docs/cross-compile.md) |
| `archs` | no | Architectures this builds for; default all. `!riscv64` excludes one. `dkbuild pkg` refuses a package whose list leaves the target out (named or needed); `world` passes over it |
| `hostdeps` | no | Packages run during the build (compilers, meson, perl): installed for the **build machine's** architecture |
| `builddeps` | no | Libraries and headers linked against: installed for the **target** architecture |
| `checkdeps` | no | Extra packages needed only by `check`. Installed in the build root when the check runs (not with `--no-check`, not with `!check`), if they are built; one that is not is left out, and the check fails on its own. They are not build-order dependencies |
| `rundeps` | no | Runtime dependencies that can't be detected (5.6) |
| `stage0deps` | no | With `selfhost` only: what the build needs instead of its own earlier package while `repo/` has none (the first build) |
| `provides` | no | Names the main package provides besides what the scan finds (5.6), e.g. `so:libgcc_s.so.1` for a link the scanner cannot see through |
| `triggers` | no | Directories whose changes run the main package's `scripts/trigger` (apk triggers; sd-tools applies `/usr/lib/sysusers.d` and `tmpfiles.d` this way). Each is passed to `apk mkpkg --trigger` |
| `noscan` | no | Paths the dependency scan (5.6) skips: globs from the package root (`*` within one component, a trailing `/**` for a whole tree). For files built for other systems that the package carries as data, e.g. metasploit's payloads |
| `replaces` | no | Packages whose files the main package may take over (apk `replaces`), for a package that supersedes another |
| `options` | no | List from 5.4 |
| `environment` | no | Shell lines, macro-expanded, run once before the steps, after the exports the options make (5.5) |
| `restore` | with `nugetdeps` or `mavendeps` | The commands that fill the store (`dotnet restore`, or `mvn`); run once per source, with the network (7, 7.4). Read only with those two options |
| `setup`, `build`, `check`, `install` | `install` yes (not for `meta`) | Shell steps, with macros (5.5). Order: `patch`, `setup`, `build`, `check`, `install`, then the strip (5.5) |
| `subpackages` | no | 5.7 |

### 5.3 Sources

```toml
source = [
    { url = "https://github.com/facebook/zstd/releases/download/v1.5.7/zstd-1.5.7.tar.gz", sha256 = "0123…cdef" },
    { url = "https://example.org/data.txt", sha256 = "0123…cdef", unpack = false },
    { git = "https://github.com/BearzRobotics/dkde.git", tag = "v0.0.3" },
]
```

The `git` entry above is the design (**Planned, not implemented**): the recipe
parser accepts it, `dkbuild fetch` refuses it ("git sources are not
supported yet") and no recipe uses one. What exists instead is a tarball of the
release, or a `snapshot:git` source (below), which is a checksummed tarball.

- A tarball entry is `{ url, sha256 }`. The file is downloaded once into the
  source cache, named by its checksum, and the build fails if the checksum
  doesn't match.
- A new version's checksum is not known before its download: the recipe carries
  the placeholder (64 zeros). `dkbuild fetch` then downloads the file once, keeps
  it in the cache under the checksum it has, and reports that checksum (the fetch
  fails until the recipe has it). It also records which checksum the URL had
  (`cache/sources/by-url/`), so another recipe with the same new URL (the LLVM
  sub-projects share one tarball), or a second fetch, is answered from the cache
  without downloading again.
- A `{ git, tag }` or `{ git, commit }` entry would clone at that tag or
  commit, resolve a tag to its commit on first fetch and record it in a
  `package.lock` next to the recipe, so later builds use exactly that commit.
  **Planned, not implemented:** there is no `package.lock` and no clone code.
- Two optional keys on a `{ url, sha256 }` entry: `unpack = false` copies the
  file as it is to `/build/sources/<name>` instead of unpacking it (72 recipes:
  jars, wheels, binaries), and `name = "<file>"` sets that file name (a plain
  name, for URLs that all end in `/download`, as crates.io's do). Any source
  that is not a tar archive or a `.zip` is copied the same way.
- A `{ url = "snapshot:<kind> <args>", sha256 }` entry is made, not
  downloaded: at fetch time an embedded script (`src/scripts/snapshot-<kind>.sh`)
  builds a reproducible tarball from pinned upstream checkouts,
  for sources no release tarball covers. The script runs in the sandbox, in
  the build machine's root, with the network: of the host it sees only its
  work directory, its log and a directory for the result. Brave's and
  Electron's also get `nodejs` from `repo/`, so that must be built first.
  The shell's umask is set to 002, whatever dkbuild's or the user's is: the
  modes are part of the tarball, and so of the recipe's checksum. `electron` (Electron tag, Chromium
  version, depot_tools commit) runs gclient, applies Electron's patches and
  installs its yarn and npm packages, so the build itself stays offline. Its
  work directory and log are in `cache/snapshots/`. A new snapshot's checksum
  is unknown until it is made: fetch keeps it under the checksum it has and
  prints it for the recipe. `git` (repository URL, tag or commit) is a shallow
  clone with all its submodules, for projects whose release archives leave
  the submodules out. `dart` (Dart tag, depot_tools commit) is the Dart SDK's gclient checkout, as
  Alpine's dart snapshot. `scratch-media` (an @scratch/scratch-gui version) downloads the
  media library that version lists, each asset checked against the MD5 it
  is named by, for Scratch Desktop. `brave` (Brave tag, pnpm version) is
  brave-core with its Linux DEPS repositories (DEPS read as data) and its
  pnpm packages; Chromium itself is Google's release tarball, a plain source.
  `euro-office` (V8 tag, GN commit) is V8 with only the DEPS entries a
  monolith build needs, for Euro-Office's x2t. `dotnet` (VMR tag, musl SDK
  version) is .NET's source with everything its offline source-only build
  needs, started from Microsoft's linux-musl SDK as the seed. `git` checks that every
  submodule is checked out with files in it before it marks a checkout done
  (a dropped connection used to leave empty ones). While a snapshot is made
  its file is `<sha256>.<url hash>.part`, so two new snapshots whose recipes
  both carry the placeholder checksum do not share one.
- The first tarball is unpacked into the build directory, and the build
  steps start inside its top directory. Further tarballs are unpacked next to
  it (`/build/<their top directory>`): a vendored dependency's source, such as
  the llama.cpp that ollama builds. `.zip` sources are unpacked the same way
  with the host's `unzip`. Sources with `unpack = false` or a `name`, and
  files that are not archives, are copied to `/build/sources/<name>`.

### 5.4 Options

| Option | Effect |
|---|---|
| `!check` | Don't run `check` (tests that need hardware or network) |
| `!cross` | Can't be cross-compiled; built only natively (6.3). **Inert:** accepted, never read: there are no cross builds yet (6.2) |
| `!strip` | Don't strip binaries |
| `!hardening` | Leave out the default hardening flags, `-fstack-protector-strong` and `-Wl,-z,relro,-z,now` (clang and GCC builds). Say why in the recipe. Builds that set their own flags (kernel, firmware, Go, Zig) are not affected by either setting |
| `!lto` | Turn off link-time optimization (when it's on by default). **Reserved, no effect yet:** accepted and never read, because no build turns LTO on (about 95 recipes already carry it, marking where LTO breaks). It is kept on purpose: LTO and other optimization and hardening flags (CFI, stack protection, `_FORTIFY_SOURCE`, PIE, RELRO) are planned as profile-level defaults that `!lto` and similar `!`-options opt a recipe out of; `lto` itself is accepted the same way |
| `static` | Link programs statically (rescue-critical tools): adds `-static` to `LDFLAGS`. Never on a recipe that ships a shared library: `-shared -static` links without a warning and gives a library that crashes its users (zstd 1.5.7-r1 crashed lld that way) |
| `bootstrap` | Part of the bootstrap set (9); built in stage 0. **Inert:** accepted, never read (about 24 recipes carry it); stage 1 builds whatever the tree asks for (7.3) |
| `selfhost` | A compiler built with itself (dotnet): the build root also gets the newest package of this recipe in `repo/`, of any version, with that build's declared subpackages (all of them, or the build does not count). With none, the first build uses `stage0deps` (a seed such as a vendor binary and what it needs). Not part of the build-root hash, so a new build does not trigger another |
| `gcc` | Build with GCC 16 and GNU binutils instead of clang (GRUB 2, GHDL): `gcc` and `binutils` join the hostdeps, and the environment gets GCC's compilers and flags, GNU tools on PATH and an rpath to `/usr/lib/gcc16/lib` (3). The recipe's `environment` can override any of it |
| `jobs:N` | At most N parallel jobs for this recipe (LLVM: `jobs:10`). Also marks it heavy: with `-P`, it builds alone (10) |
| `zigdeps` | Zig dependencies fetched on the host into the shared `cache/zigpkg/` and laid in the source tree as `zig-pkg/` (7.4) |
| `godeps` | Go modules downloaded on the host (`go mod download`, needs `go`) into the shared module cache `cache/gomod/`; the build gets `GOMODCACHE`, `GOPROXY=off`, `GOFLAGS=-mod=mod` (7.4) |
| `npmdeps` | npm packages of every `package-lock.json` in the recipe's unpacked sources (any of them), fetched into the shared `cache/npm/` (each checked against its lockfile integrity hash); the build installs offline with `npm ci` (7.4) |
| `yarnberry` | With `npmdeps`, for a recipe that installs with yarn 2+: corrects the line continuations of the `YARN_*` export in the build script (without it dash stops with `export: \: bad variable name`). A separate option so that no other recipe's script hash changes |
| `gradledeps` | Gradle dependencies resolved once per source, in the build root with the network, into the shared Maven-layout `cache/maven/`; then the build runs Gradle offline against it. Needs a `gradle-<version>-bin.zip` source and `unzip` in `hostdeps` (7.4) |
| `mavendeps` | Apache Maven projects: the first build of a source runs the recipe's `restore` step (the `mvn` commands that make Maven fetch everything the build needs: plugins and dependencies) once with the network, with the recipe's own Maven (an `apache-maven-<version>-bin.tar.gz` source, `unpack = false`) and a private local repository; what it downloaded goes into the shared Maven-layout `cache/maven/` (the store gradledeps fills too) and `cache/mavendeps/<sha256>.list` lists it. Builds get `mvn` on PATH with the store (a `file://` repository) as the mirror of every repository (7.4) |
| `nugetdeps` | NuGet packages: the recipe's `restore` step (its `dotnet restore` commands) runs once per source with the network, in the build root, and the packages go into the shared `cache/nuget/` (a local NuGet feed); every build has `$DKBUILD_NUGET` (the store, read-only) and restores with `--source $DKBUILD_NUGET` offline (7.4) |
| `gemdeps` | Ruby gems of every `Gemfile.lock` in the recipe's unpacked sources, fetched into the shared `cache/gems/` (checked against the lockfile's CHECKSUMS, or rubygems.org's sha256), always the ruby-platform gem; laid into `vendor/cache` for `bundle install --local` (7.4) |
| `cargodeps` | Rust crates vendored on the host (`cargo vendor`, needs `cargo`) into the shared `cache/crates/`, laid in as `vendor/` with a `.cargo/config.toml` pointing at it; build with `--offline` (7.4). The Cargo project is the one at the top of the source, or else the first `Cargo.lock` below it; `vendor/` and `.cargo/` stay at the top either way. A further unpacked source with a `Cargo.lock` at its top is vendored too, in its own directory |
| `pubdeps` | Dart packages of every `pubspec.lock` in the recipe's unpacked sources, fetched from pub.dev into the shared `cache/pub/` (each checked against the lockfile's sha256); unpacked into a pub cache in the source tree (`$PUB_CACHE`, `.dkpub`) for `dart pub get --offline --enforce-lockfile` |
| `hackagedeps` | Haskell packages pinned in the recipe's `files/hackage.lock` (tarball and `.cabal` revision sha256s), fetched from Hackage into the shared `cache/hackage/`; in the build, `.dkhackage/` is a cabal `file+noindex` repository and `CABAL_DIR`'s only one, offline (7.4) |
| `pydeps` | Python packages pinned in the recipe's `files/python.lock` (pure-Python wheels, else source distributions, with sha256s), fetched from PyPI into the shared `cache/python/`; in the build, `.dkpython/` is pip's and uv's only source, offline, without build isolation (7.4) |
| `meta` | A meta-package: no source and no steps, only `rundeps` (`base`, `desktop-hyprland`) |
| `rootlayout` | May install outside `/usr /etc /var /opt /boot` (base-files: `/dev`, `/proc`, the usr-merge links); waives the top-level directory check of the policy checks (below) |
| `!libs-main` | Do not make `-libs` depend on the main package (5.7): for a library that works without the files left there |
| `!repo-iso` | Keep the package off the repository discs of `dkbuild discs` (8): for packages whose licence or size forbids shipping them. A package on the disc may not depend on one left out |
| `recipetests` | dktest: every recipe's `test.toml` (5.10) is laid into the build root as `/dkbuild/tests/<recipe>.toml` and hashed with this recipe's own inputs, so a changed test rebuilds this recipe and no other |
| `cargolock=<dir>` | With `cargodeps`: the Rust project at `<dir>` of the source ships no `Cargo.lock`, so the recipe keeps one in `files/Cargo.lock` and the fetch vendors with it (a directory and `cargodeps` are required). The build copies the lock into `<dir>` and puts `vendor/` and `.cargo/` there instead of at the top |
| `cargopath=vendor/<name>=<sha256>` | With `cargodeps`: the project's `Cargo.toml` has a path dependency `vendor/<name>` that its own build downloads into place before cargo runs, so the release tarball has no such directory. The sha256 is that of one of the recipe's `source` entries (an archive with one top directory, usually `unpack = false`); the fetch unpacks it there (top directory stripped, refused if `vendor` is a link out of the source) and runs `cargo vendor --no-delete`, so the directory is kept and is stored and laid like a crate the project carries. The list's key follows the option. Only `vendor/<name>`, one level; may be given several times |
| `npmskip=<glob>` | With `npmdeps`: a `package-lock.json` or `pnpm-lock.yaml` whose path matches the `find -path` pattern (`*/test/*`) is not read. For lockfiles that are test fixtures or belong to other projects in the source. Letters, digits, `.`, `_`, `-`, `+`, `/` and `*` only; may be given several times. The list is kept per source archive: after changing the skips, delete `cache/npmdeps/<sha256>.list` to fetch again |

Options may be written with a `!` in front, and dkbuild strips it before
looking the name up, for any option; the `!` is a convention for a switch that
turns a default off. Only `!check`, `!strip` and `!libs-main` change what a build does, and
`!repo-iso` what a disc holds; the build never reads `!cross` or `!lto`. An
option that is not in this table, and not `jobs:N`, `cargolock=<dir>`, `cargopath=…` or `npmskip=…`, is an
error. What a build actually reads is `!check`, `!strip`, `!libs-main`, `static`, `gcc`,
`selfhost`, `jobs:N`, `meta`, `rootlayout`, `recipetests`, `yarnberry`, `cargolock=<dir>`, `cargopath=…`, `npmskip=…` and
the `*deps` options.

**Policy checks.** After `install` and before packaging, a build fails if
`$pkgdir` has a top-level directory outside `/usr /etc /var /opt /boot` (unless
`rootlayout`), anything in `/usr/lib64` (musl's loader only searches
`/usr/lib`; `%cmake` sets the libdir for this), anything in `/usr/local`, or
files in `/run` or `/var/run` (a tmpfs made at boot: empty directories there
are dropped with a note, and `tmpfiles.d` makes them at boot).

Before those checks, `/usr/share/info/dir` and `/usr/lib/charset.alias` are
removed: many installs make them, and no package can own them, as a second
package with its own copy could not be installed beside it.

### 5.5 Macros

Macros expand to the commands every recipe would otherwise repeat. They
hold the toolchain decisions in one place, per target (6.1).

A macro expands only where `%name` starts a word: at the start of a step or
after white space. `%%` is a literal `%`. A `%` anywhere else, and a `%name`
that is not a macro, is left as it is (printf formats such as `%s`, shell
suffix removal such as `${f%pcap}`); an unknown macro is therefore not an
error, and a misspelled one fails in the build as "command not found".

| Macro | Expands to |
|---|---|
| `%configure` | `./configure` with `--prefix=/usr`, `--sysconfdir=/etc`, `--localstatedir=/var`, `--build`/`--host` when cross-compiling (never, today: 6.2). Shared and static libraries both; the static ones go to `<name>-static` (5.7) |
| `%make` | `make -j$jobs` with `CC`, `CXX`, `AR`, `NM`, `RANLIB` set to the LLVM tools |
| `%make_install` | `make DESTDIR=$pkgdir install` |
| `%meson` | `meson setup build --prefix=/usr --buildtype=release --wrap-mode=nodownload -Dwerror=false -Ddefault_library=both`, plus the target's cross file when cross-compiling. Shared and static libraries both, as `%configure` |
| `%meson_build`, `%meson_install` | `ninja -C build`, `DESTDIR=$pkgdir ninja -C build install` |
| `%cmake` | `cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_BUILD_TYPE=Release`, plus the target's toolchain file when cross-compiling. Without the libdir, GNUInstallDirs picks `/usr/lib64` on x86_64, which musl's loader never searches; a package that installs there fails the policy check |
| `%cmake_build`, `%cmake_install` | `cmake --build build`, `DESTDIR=$pkgdir cmake --install build --strip` |
| `%zig_build` | `DESTDIR=$pkgdir zig build --release=safe --prefix /usr -Dcpu=$zig_cpu --system zig-pkg -j$jobs`. A native build leaves out `-Dtarget` (with an explicit target Zig treats the build as a cross build and does not ask pkg-config for system libraries); a cross build would add `-Dtarget=$zig_target`. `--system zig-pkg` always: the dependencies are the ones `zigdeps` laid there (7.4) |
| `%kernel_make` | `make LLVM=1 ARCH=$kernel_arch` |

A step runs in this order: `patch` (the recipe's `patches`, in `$srcdir`),
`setup`, `build`, `check` (skipped by `!check`, and by `--no-check` on `pkg` and
`world`), `install`, then the strip (5.7). Each starts in `$srcdir`. A recipe
with `nugetdeps` or `mavendeps` also has `restore`, which runs earlier, once
per source, with the network (7).

Before the first step the script exports, in this order: the variables below
and the default flags (with `RUSTFLAGS` where it applies, below); for `gcc`,
GCC's environment (3); what each `*deps` option needs; then the recipe's `environment`; then `$pkgfiles`. The per-option
exports are `GOMODCACHE`, `GOPROXY=off`, `GOSUMDB=off`, `GOTOOLCHAIN=local`,
`GOFLAGS=-mod=mod` for `godeps`;
for `npmdeps` an offline npm cache and, for pnpm and yarn 2+ lockfiles, a
loopback registry on `127.0.0.1:4873` served from the store (the sandbox's `lo`
is up) with the `YARN_*` and `pnpm` settings; `PATH` with an always-offline
`gradle` wrapper (native integration off) for `gradledeps`; `PATH` with an
`mvn` wrapper that uses the store for `mavendeps`; `NUGET_PACKAGES`,
`DKBUILD_NUGET`, `HOME=/tmp` and the .NET telemetry switches for `nugetdeps`;
`BUNDLE_*` and `GEM_HOME` for `gemdeps`; `PUB_CACHE` for `pubdeps`; cabal's and
`$DKBUILD_HACKAGE` for `hackagedeps`; pip's, uv's and `$DKBUILD_PYTHON` for
`pydeps` (7.4).

Progress lines are colored by what they report (built green, failures red,
skips yellow, ...) on a terminal; `--color=always` keeps the colors through a
pipe such as `tee`, `--color=never` or `NO_COLOR` turns them off.

After `pkg` or `world`, `logs/<arch>/last-run.txt` (and a dated copy in
`logs/<arch>/runs/`) lists what failed, each with its build log, what was not
built because its recipe changed without a release bump, and what was skipped
because something it needs failed. With `--keep-going` a recipe changed
without a bump does not stop the run; it is listed there. `dkbuild outdated`
lists those recipes without building anything, and `outdated --bump` raises
their `release`.

Build roots are made in `work/<name>/`, or in `$DKBUILD_FAST_WORK/<name>/`
when that variable is set (a faster disk than the project's), and only while
that file system has 30 GB free, or 100 GB for a heavy recipe (`jobs:N`), so a
small fast disk is never filled. (Heavy recipes were kept off it at first; a
Firefox build root on a shingled hard disk stalled the whole machine.)

Variables available in every step: `$name`, `$version`, `$release` (the
recipe's), `$pkgdir` (the install root, `/destdir`), `$srcdir`,
`$jobs` (`-j`, capped by a recipe's `jobs:N`), `$target` (the LLVM triple),
`$arch`, `$zig_target`, `$zig_cpu`, `$pkgfiles` (the recipe's `files/`,
`/dkbuild/files`), `$CC`, `$CXX`, `$CFLAGS`, `$CXXFLAGS`, `$LDFLAGS`. The
profile's kernel `ARCH` is not a variable: `%kernel_make` carries it.

Default flags for every target: `CC` and `CXX` are `clang`/`clang++
--target=<triple>`; `CFLAGS` and `CXXFLAGS` are `-O2 -march=<baseline CPU>`;
`LDFLAGS` is `-fuse-ld=mold -Wl,--undefined-version` (plus `-static` with the
`static` option; the linker is `profile.default_linker`, lld until 2026-12-25).
The flag stays from the lld days: lld rejects version scripts that
name undefined symbols and many packages ship such scripts (zlib and
LVM2 in the DKRescue build). `FORCE_UNSAFE_CONFIGURE=1` is exported too, so
autotools packages that refuse to configure as root (tar, cpio) do, as every
build runs as root of its user namespace.
`RUSTFLAGS` is `-C target-feature=-crt-static` (`+crt-static` with the `static`
option), exported only for a recipe with `rust` in its `hostdeps`: Rust's musl
targets link static by default, which cannot use the system's shared libraries
(a program given `/usr/lib/libcap.so`, or `libfreetype.a` without the libraries
it needs), so Rust programs link dynamic against the system's musl, as in Alpine
and Chimera. Only for those recipes because the line is part of the script hash
(7.2): in every recipe it rebuilt the whole tree. The `rust` recipe itself has no
`rust` in its `hostdeps` and manages its own flags.

Every build step also gets `SOURCE_DATE_EPOCH=1767225600` (2026-01-01 UTC) in its
environment, not in the script (so it is not part of the script hash): a build
date or file time that a package embeds (OpenSSL's "built on", Python's `.pyc`
and documentation dates) is then the same in every build, a rebuild comes out
identical, and the early cutoff (7.2) stops the cascade there.

### 5.6 Dependencies found automatically

After `install`, dkbuild scans `$pkgdir`:

- **ELF files:** each shared library a program needs (`DT_NEEDED`) becomes a
  dependency on `so:<soname>`, and each library the package ships in
  `/usr/lib` becomes a `so:<soname>` provide. Matching across packages is then
  apk's job. A library in a subdirectory (`/usr/lib/ollama`, perl's `CORE/`)
  is private, found through an rpath: it is not provided to other packages, and
  a need it meets is not a dependency (two packages each carrying a private
  ggml must not conflict). A sibling package of the same recipe that needs a
  private library gets an exact dependency on the package that ships it
  (`libpulse-libs` on `libpulse=<version>-r<release>` for
  /usr/lib/pulseaudio/libpulsecommon). A library in `/usr/lib` without a
  soname (tcl's `libtcl8.6.so`) provides its file name. Another recipe that
  links a private library through an rpath (perl's `CORE/libperl.so`) needs
  the owning recipe to declare it in `provides`.
- **pkg-config files:** each `.pc` provides `pc:<name>`, and each
  `Requires:` becomes a dependency.
- **Commands:** each executable in `/usr/bin`, `/usr/sbin` or `/bin` provides `cmd:<name>`.
- **Alpine's musl name:** a symlink `/usr/lib/libc.musl-<arch>.so.1` provides
  `so:libc.musl-<arch>.so.1` (musl-alpine-compat, for programs built on Alpine);
  musl itself also provides `so:libc.so`.

The scans run per package, after the split (5.7), so a `-devel` package
provides the `pc:` names and the main package the `so:` ones. A dependency
a package satisfies itself is dropped. Provides carry a version, because
apk only chooses a provider automatically for versioned provides: `so:`
names get `=0`, `cmd:` and `pc:` names the package's version. Only 64-bit
little-endian ELF files are read; static executables have no `DT_NEEDED` and
so need nothing.

`rundeps` is only for what can't be seen this way: scripts calling other
programs, data packages, plugins loaded with `dlopen`.

### 5.7 Subpackages

```toml
[subpackages.devel]
summary = "Headers and development files"
paths   = ["/usr/include", "/usr/lib/*.so", "/usr/lib/pkgconfig", "/usr/share/pkgconfig", "/usr/lib/cmake", "/usr/share/aclocal"]

[subpackages.static]
summary = "Static libraries"
paths   = ["/usr/lib/*.a"]

[subpackages.doc]
summary = "Manual pages and documentation"
paths   = ["/usr/share/man", "/usr/share/doc", "/usr/share/info"]
```

`<name>-devel`, `<name>-static`, `<name>-doc` and, for a package that also ships programs, `<name>-libs` (its shared libraries: `/usr/lib/*.so.*` and any real `*.so` file) are created **by default**
with the paths above. A recipe lists `subpackages` only to add more or to
change those; one with the same name replaces the default, and declared
subpackages are matched before the defaults. Files are moved, not copied:
each file belongs to exactly one package, the first subpackage whose path
matches it (a path matches a file, or a directory above it; `*` matches
within one path component). A subpackage that gets no files isn't made,
unless it says `empty = true` (a group that only depends on others). A
subpackage can also list `depends` (packages it needs besides what the scan
finds), `install_if` (apk installs it automatically once all of those are
installed) and `provides` (names it provides besides what the scan finds, like the
top-level `provides`: `so:libgccjit.so.0` for a library kept in a directory the
scan does not read). firmware-linux uses both: `firmware-linux-amdgpu` has
`install_if = ["firmware-linux-gpu"]`, so a system gets either just the
firmware it names, or a whole group. A `*.so` pattern matches only symlinks (the development link), so a real `libfoo-1.2.so` is never taken into `-devel`. A package that is only a library has no `-libs`: its libraries stay in the main package. Nor does `-libs` take a symlink that leads to a file staying in the main package (rust's `/usr/lib/librustc_driver-*.so`, a link into `/usr/lib/rustlib`): the link stays too. When `-libs` exists, `-devel` depends on it.
Directories that the split leaves empty are removed; empty directories the
package installed itself stay.

`with_main = true` marks a subpackage that is part of what the package is to those
who build against it, split out only so that installed systems can do without it
(one library per graphical toolkit): a build root that takes the package takes it
too, and `<name>-devel` depends on it. Programs find it through the library
names the scan records; a program that loads it another way (a GObject
introspection typelib) has to name it in `rundeps`.

An entry of a subpackage's `depends` written `<name>=@built` is replaced with
`<name>=<version>-r<release>`, the version of `<name>` (or of `<name>-devel`)
that was in the build root; the build fails if neither was. zfs uses it to pin
its kernel modules to the kernel they were built for.

**`-libs` and its main package.** Programs that link a library depend (through
its `so:` name) on `-libs` alone, so `-libs` depends on the main package, at
the same version, when that holds a file the libraries could need when they
run: GSettings schemas and other data, configuration, plugins, type libraries,
helper programs. These do not count: programs in `bin` and `sbin`; headers,
`.a` and `.la` files and other things only a build uses; documentation,
translations, shell completion, desktop entries and application icons; service,
PAM, cron, logrotate, sysusers and tmpfiles files; and modules for Python
(`site-packages`), Perl (`vendor_perl`) and Ruby (`vendor_ruby`). The list is
`not_for_libraries` in `src/split.zig`. The build prints the first file that
made the dependency. It goes by where a file is, so it can be wrong either way:
`!libs-main` (5.4) leaves the dependency out, and `[subpackages.libs]` with
`depends` adds one by hand (a `-libs` that already names the main package
there is left as it is). The dependency counts as part of what a build
produced, so a rebuild with the same files that gains it is published as the
next release. It changes nothing in build roots, which hold the main package
anyway. A package already in the repository gains it only when it is built
again, and an installed system only when its version or release goes up.

Static libraries are a first-class product, not an afterthought: musl makes
fully static programs practical, which is why `-static` is its own package.
The `%configure` and `%meson` macros build shared and static libraries both,
and a recipe turns static ones off only for a stated reason (spirv-tools: its
CMake config would point every user at a `.a` in a package they don't
install). CMake projects mostly build one kind or the other; their recipes
choose.
`<name>-devel` depends on `<name>-libs` when the package has one and on
`<name>` otherwise, at the same version, and `<name>-static`
depends on `<name>-devel`, so installing the static library brings the
headers it is used with. Keeping headers, static libraries and manuals in
their own packages lets an image leave them out (8).

**Stripping.** After `install`, unless `!strip`, ELF files are stripped
(`llvm-strip --strip-unneeded`) and static archives lose their debug
information (`--strip-debug`). Object files (`*.o`, musl's `crt1.o`) are left
alone, and a file is an ELF file only if it starts with the ELF magic.

### 5.8 Example recipes

**Autotools, with a musl patch:**

```toml
name      = "lvm2"
version   = "2.03.35"
release   = 1
summary   = "Logical Volume Manager"
license   = "GPL-2.0-only AND LGPL-2.1-only"
homepage  = "https://sourceware.org/lvm2/"
patches   = ["lvm2-2.03.35-musl_stdio-1.patch"]
builddeps = ["libaio", "util-linux"]

source = [
    { url = "https://sourceware.org/pub/lvm2/LVM2.2.03.35.tgz", sha256 = "<sha256>" },
]

build = '''
%configure --disable-udev_rules --disable-udev_sync \
           --with-default-locking-dir=/run/lock/lvm
%make
'''
install = '''
%make_install
'''
```

**Meson:**

```toml
name    = "seatd"
version = "0.9.1"
release = 1
summary = "Seat management daemon and library"
license = "MIT"

source = [
    { url = "https://git.sr.ht/~kennylevinsen/seatd/archive/0.9.1.tar.gz", sha256 = "<sha256>" },
]

build = '''
%meson -Dlibseat-builtin=enabled -Dserver=enabled -Dexamples=disabled
%meson_build
'''
install = '''
%meson_install
'''
```

**Zig:**

```toml
name      = "dkde"
version   = "0.0.3"
release   = 1
summary   = "A small Wayland desktop shell"
license   = "MIT"
hostdeps  = ["zig"]
builddeps = ["gtk4-devel", "gtk4-layer-shell-devel", "wayland-devel", "harfbuzz-devel"]
rundeps   = ["labwc", "seatd", "dbus"]

source = [
    { url = "https://github.com/BearzRobotics/dkde/releases/download/v0.0.3/dkde-v0.0.3.tar.gz", sha256 = "<sha256>" },
]

install = '''
%zig_build
'''
```

### 5.9 Importing recipes from other distributions

dkbuild builds only TOML recipes. Recipes from elsewhere are converted by a
separate step. Design record: `docs/decisions/0002-cbuild-importer.md`.

**Chimera `cbuild` templates (`template.py`) are the main source**
(**implemented**). Chimera is also musl, LLVM and apk, so most packages apply
directly:

```
dkbuild import-cbuild [--out DIR] [--force] <template.py | package dir>...
```

writes a **draft** `DIR/<name>/package.toml` (default `imported/`), copies the
template's `patches/` and `files/`, prints a report, and says whether the draft
passes the recipe check. It reads the template as *text* and never runs it.
A draft that is there already may have been finished by hand: it is replaced
only with `--force`. `patches/` and `files/` are copied file by file; a link is
followed only to a file inside the template tree (its category, or a whole cports
checkout), no link is made or written through, and whatever is left out is a
`TODO(cbuild)`. Every TODO of the report is in the draft too. An unknown option
or an `--out` without a directory stops before anything is converted.

- **Declarative variables map onto fields** (5.2): `pkgname`, `pkgver`,
  `pkgrel` (+1: cbuild counts from 0), `pkgdesc`, `license`, `url`, `source`
  with `sha256` (paired by position; an f-string over earlier variables such as
  `pkgver` is resolved), `hostmakedepends`, `makedepends`, `checkdepends`,
  `depends`, and the `options` and `archs` we know. `tool_flags` become
  `export` lines in `environment`.
- **`build_style` maps onto the macros of 5.5:** `gnu_configure`, `configure`,
  `meson`, `cmake` and `makefile`, with `configure_args`, `make_build_args`,
  `make_install_args` and `make_check_args`. A `do_build`-style function
  replaces the style's step; `pre_*` and `post_*` hooks go around it.
- **Functions are translated only when trivial:** `self.do(...)` with plain
  string arguments (`make_jobs` -> `$jobs`, `destdir` -> `$pkgdir`), and
  `install_license`, `install_file`, `install_bin`, `install_man`,
  `install_dir` and `uninstall`. **Every other statement stays in the step as
  a `# TODO(cbuild): <the Python line>` comment**, and in the report.
- **Dropped, and reported:** variables with no equivalent (`hardening`,
  `compression`, `renames`, `provides`, ...), options and archs we do not
  know, and cbuild's subpackage classes beyond our defaults.
- **Dependency names are Chimera's** (`zlib-ng-compat-devel`, `openssl3-devel`)
  and are listed for review.
- cports is BSD-2-Clause; every draft names its source template and keeps the
  attribution.

Tried on real cports templates: `zstd` and `dinit` come out almost complete
(one `for` loop and one `with pushd` block left as TODOs); `lvm2` and `curl`
list their service files, a module-level `if`, and a file-rewriting block.
It is a typing aid, not a compiler: a draft with TODOs is not expected to
build.

A Solus `package.yml` importer (reading them with `yaml-zig`) was planned as a second path and was **dropped**:
recipes are written from Chimera's templates (above, `import-cbuild`) and from Alpine's packaging. There is no YAML code in `src/`.

### 5.10 Package tests (`test.toml`)

A recipe may keep tests for what it installs in `packages/<letter>/<name>/test.toml`, beside `package.toml`. The package does not
ship them and is not rebuilt when they change: the `dktest` recipe has the option `recipetests` (5.4), which lays every recipe's test
file into its build, and `dktest` installs them in `/usr/share/dktest/tests/<recipe>.toml`. On a system, `dktest` runs the tests of
the packages that are installed (docs/dktest.md has the format and the command).


## 6. Architectures

Only `x86_64` is built, imaged and tested today. The `aarch64` and `riscv64`
profiles exist and the cross files below are generated from them (unit-tested).
`pkg`, `world` and `outdated` take `--arch=ARCH` (default: the architecture
dkbuild itself runs on); a build keeps the build machine's profile (`host`)
apart from the target's. A target other than the build machine's is refused:
cross builds are not implemented. A native build on another architecture takes
that path with host = target (not tried: there is no such base yet). 6.2 to 6.4
are the design for the rest: **Planned, not implemented.** The order of work is
in `docs/cross-compile.md`.

### 6.1 Target profiles

Each architecture is a TOML file in `profiles/` (`<arch>.toml`), holding everything
architecture-specific so recipes don't have to:

| Field | x86_64 | aarch64 | riscv64 |
|---|---|---|---|
| LLVM triple | `x86_64-fenriros-linux-musl` | `aarch64-fenriros-linux-musl` | `riscv64-fenriros-linux-musl` |
| Baseline CPU | `x86-64` | `armv8-a` | `rv64gc` |
| Zig target and CPU | `x86_64-linux-musl`, `baseline` | `aarch64-linux-musl`, `baseline` | `riscv64-linux-musl`, `baseline_rv64` |
| Kernel `ARCH` | `x86` | `arm64` | `riscv` |

A profile has no boot field (`dkbuild check` rejects one): the bootloader is
chosen by the image and the packages (below).

The vendor field is `fenriros`. Nothing depends on it: DKRescue's clang builds
and runs programs with any vendor (tested, 9.2), and the target's runtime is
found in LLVM's plain layout. (The Chimera prototype this replaces needed its
own `chimera` vendor, because Chimera's compiler looks for its runtime under
`<arch>-chimera-linux-musl`.)

From a profile, dkbuild generates the Meson cross file, the CMake
toolchain file and the `configure` `--host` value for a cross build. The
files are produced by `src/profile.zig` (and unit-tested) but no build writes
them into a build root yet, and the macros refer to them only when the target
differs from the build machine, which never happens: every build today has the
same profile as host and as target.

**Decided for installed UEFI systems: systemd-boot.** It is built from
systemd's source with only the boot manager and `bootctl` (as Chimera does),
so it needs no systemd as init. The EFI system partition is mounted at `/boot`
and holds the kernels; `gen-systemd-boot` writes Boot Loader Specification
entries (normal and recovery) for every `/boot/vmlinuz-*`, and the `linux`
package runs it after each install or upgrade (docs/install.md).
**Live ISOs:** dklilo (packaged, 0.0.4) is the bootloader of the live ISOs, a
hybrid image that boots on BIOS and on UEFI (8). GRUB is also packaged (built
with GNU binutils through the `gcc` option). **Still OPEN:** installed BIOS
machines (docs/install.md describes them; none has been verified) and the
bootloader of `aarch64` and `riscv64`.

### 6.2 Cross-compiling

**Planned, not implemented.** What exists: the profiles and generated cross
files (6.1), the `isCross` switch in the macros and in the environment
(`--sysroot`), and nothing that turns it on. Every build is made in one root:
`hostdeps` and `builddeps` are installed (stage 1: laid over the DKRescue root,
7.3) into the same root, for the one architecture, and there is no `/sysroot`.
The design:

LLVM is a cross compiler already: one Clang targets every architecture.
A cross build has two roots:

- **The build root**, for the build machine's architecture: `hostdeps`, the
  toolchain, and the tools that run during the build.
- **The sysroot**, for the target architecture, at `/sysroot` inside the
  build root: `builddeps`, installed with `apk add --root /sysroot
  --arch <target>`. Clang is pointed at it with `--sysroot`.

The target's compiler runtime (compiler-rt builtins and CRT objects,
libunwind, libc++) and musl are ordinary packages, built for each target
and installed into the sysroot like any other dependency.

**Zig 0.17's libc detection** asks `cc -print-file-name=crtbeginS.o` and
expects GCC's file names (Codeberg ziglang/zig#36919). The plan is for the
compiler-rt package to provide `crtbegin.o`, `crtbeginS.o`, `crtend.o` and
`crtendS.o` as links to its `clang_rt.*` objects, as the DKRescue toolchain
build did, until Zig fixes this. The tree's `llvm` recipe does this since r11
(compiler-rt is part of `llvm-clang`); cross sysroots are not checked.

### 6.3 Native builds for what won't cross

**Planned, not implemented.** `!cross` is accepted and never read (5.4), and
no recipe or recipe tree has a `qemu-user` or `binfmt_misc` setup in dkbuild
(`qemu` and `qemu-server` exist as ordinary packages). The design:

Some packages can't be cross-compiled (their build runs programs it just
built). They're marked `!cross` and built **natively** in a build root of
the target architecture, run through `qemu-user` registered with
`binfmt_misc`. It's slow, so it's the exception.

**OPEN:** whether `qemu-user` is itself built with dkbuild, and how the
`binfmt_misc` registration is set up on the build machine.

### 6.4 Bootstrapping a new architecture

**Planned, not implemented** (the `bootstrap` option is inert, 5.4):

1. Cross-build the base set (`bootstrap` option) from `x86_64`: musl,
   compiler-rt, libunwind, libc++, LLVM, and enough tools to build the rest.
2. Build the rest of the tree for that architecture, cross where possible
   and natively through `qemu-user` where not.
3. On real hardware of that architecture, rebuild everything natively
   to check the packages are complete.

## 7. A build

For each recipe, in dependency order:

1. **Fetch** (network allowed): download missing sources into the cache and
   check their checksums, make `snapshot:` sources (5.3), and vendor the
   dependencies of recipes that ask for it (`zigdeps`, `godeps`, `cargodeps`,
   `npmdeps`, `gemdeps`, `pubdeps`, `hackagedeps`, `pydeps`), on the host, into
   the shared stores of 7.4. `dkbuild fetch` does only this step. (The stores of
   `gradledeps`, `mavendeps` and `nugetdeps` are filled in step 3, by a build.)
2. **Prepare the build root:** a new directory in `work/`. Stage 1, the only
   path implemented: the DKRescue root (`rootfs/dkrescue`) is the lower layer
   of an overlay and the in-tree packages the recipe needs are laid over it
   with `apk extract` (7.3); the sources are unpacked into `/build` and the
   recipe's `patches/` and `files/` copied to `/dkbuild` (5.3). **Planned, not
   implemented:** apk-tools installing `hostdeps`, the toolchain and the base
   build set into it, plus the sysroot for cross builds (6.2). Nothing from
   previous builds is reused except through packages.
3. **Restore** (`gradledeps`, `nugetdeps` and `mavendeps` only; the only other
   step with network): once per source, in the build root with the network, the
   recipe's `restore` commands (NuGet, Maven) or Gradle's own resolution run and
   fill the store (7.4); then the network is off again.
4. **Enter the sandbox** (7.1) and run `patch`, `setup`, `build`, `check`
   (unless `!check` or `--no-check`) and `install` (5.5).
5. **Finish:** (the strip, unless `!strip`, is the end of the sandbox script.)
   Apply the policy checks of 5.4 (no files outside `/usr`, `/etc`, `/var`,
   `/opt` and `/boot`, unless `rootlayout`; nothing in `/usr/lib64` or
   `/usr/local`; no files in `/run`), split subpackages (5.7) and scan
   dependencies (5.6).
6. **Package:** `apk mkpkg --compression zstd:19` (about half the size of apk's
   default deflate, and faster to unpack) for each package, into
   `repo/<arch>/`; then `apk mkndx` updates and signs that architecture's
   index.
7. **Remove the build root** (kept with `--keep-root`, for debugging).

The log of every step goes to `logs/<arch>/<name>-<version>-r<release>.log`;
the log of an earlier build of the same version and release is kept beside it
as `<name>-<version>-r<release>.1.log`, `.2.log`, ... (oldest first).
Packages whose recipe sets `selfhost` (a compiler built with itself) also get
their own newest package from `repo/` in the build root; the first build uses
`stage0deps` instead (5.4).

### 7.1 Sandbox

Every build runs in new **user, mount, PID, network, UTS and IPC
namespaces** (`src/sandbox.zig`, **implemented**), written against the
system calls directly:

- **Unprivileged:** a user namespace maps the building user to root inside
  (`setgroups` denied, one uid and one gid mapped), so dkbuild needs no root
  on the build machine. `dkbuild image` with users is the exception: it also
  maps the user's sub-id range (`/etc/subuid`, `/etc/subgid`, through
  `newuidmap` and `newgidmap`), so the files of other users in the image keep
  their owners.
- **The root is an overlay.** The base image (stage 0, 9.2) is the read-only
  lower layer; the build writes to a throwaway upper layer. The unpacked image
  is never modified and is shared by every build. The directories the build
  needs from the host (`/build`, `/destdir`, `/dkbuild`, the repository, the
  keys) are bind mounts, read-only where they can be. `pivot_root` then makes
  the overlay the root and detaches the host's tree.
- **No network:** the network namespace has only `lo` (brought up). The one
  exception is the `restore` step (7, step 3).
- **Its own `/proc`, `/dev`** (a tmpfs with `null`, `zero`, `full`, `random`,
  `urandom` and `tty` bound from the host, `/dev/shm`, a private `devpts`
  instance with `/dev/ptmx` for programs that need a pseudo-terminal, and the
  `/dev/fd`, `stdin`, `stdout` and `stderr` links), **`/tmp` and `/run`.**
- **The environment is only what dkbuild gives it:** `PATH` and `HOME`, plus
  `SOURCE_DATE_EPOCH` in the build and packaging runs (5.5); nothing leaks from
  the host.
- **When the build ends, the kernel ends every process in it and removes
  every mount.** The sandbox runs in a re-executed copy of dkbuild
  (`sandbox-child`), is killed if dkbuild dies (`PR_SET_PDEATHSIG`), and the
  PID namespace takes every process with its first. Nothing is left running or
  mounted (`tests/sandbox.sh` checks both from outside).

One `pkg`, `world` or `prune` works in a tree at a time (`work/dkbuild.lock`; a
second stops at once). Downloads and each source's vendoring have locks of their
own (`cache/locks/`), so `fetch` may run beside a build. What the host does with
files a source or a build made is done in a sandbox too, or without following
any link: laying vendored dependencies into the source, unpacking a second
source over the first, packaging and signing (a layer the build never wrote to).

### 7.2 Rebuilds

Next to each built package dkbuild writes `repo/<arch>/<name>.dkhash`:

- `version`: the `version-release` it was built as;
- `inputs`: a hash of the recipe's **own inputs** (`package.toml`, everything
  under `patches/`, `files/` and `scripts/` with their symbolic links and
  executable bits, and the architecture profile). `scheme: 2` in the record says
  links and modes are counted; `scheme: 3` (2026-12-27) that `package.toml` is
  hashed without its comments and blank lines (outside strings: the build
  scripts keep their own shell comments), so notes can be moved to `NOTES.md` or
  reworded without a rebuild. An older record is compared the old way, so a
  change of scheme rebuilds nothing; `pkg` and `world` write a record that still
  matches back in scheme 3 when they plan, since scheme 2 can only be checked
  while the recipe's comments are as they were built;
- `deps`: a hash of its **build root**: the in-tree packages laid into it from
  `repo/` (`tree.needs`: its `hostdeps` and `builddeps`, and what those need to
  build and run), each by name and by what it produced (`output` for the tools
  it runs, `interface` for what it links against);
- `output`: a hash of what this build **produced**: every path of every
  package it made, with type, permission bits and contents (file data, link
  target). No timestamps or owners, so an identical rebuild hashes the same;
- `interface`: the part of that a package building against it can see (below);
- `script`: the recipe's build script with dkbuild's macros expanded (one job,
  a fixed source directory, so it is the same on every machine). When a macro
  changes (`%configure` started building static libraries), every recipe that
  uses it is rebuilt, and published as the next release only if its package
  came out different, as for a changed build root. A record without it (from
  before it was recorded) is taken as current.

| Same version-release? | Own inputs | Build root | Result |
|---|---|---|---|
| no, or no package yet | | | build |
| yes | **changed** | | **error:** bump `release` (`--force` overrides) |
| yes | same | same outputs | skip: "up to date" |
| yes | same | changed outputs | rebuild; then, if it came out **identical**, keep the package in `repo/` as it is; if **different**, publish it as the next release (dkbuild bumps `release` in the recipe) |

The error is decided before anything builds. The build-root comparison is
made when the package's turn comes, after everything in its build root has
been built in this run (src/sched.zig), because it depends on what those
builds produced.

**Early cutoff.** Because the build root is hashed by outputs, a dependency
that is rebuilt and comes out identical (a new build tool, a comment, a
release bump that changes nothing) stops the cascade: nothing above it is
rebuilt. The build tools of a dependency are not in a package's build root, so
they never count (adding rsync, which linux-headers uses, rebuilds
linux-headers and nothing else). A build that is not reproducible (it embeds a
date or a path) never cuts off; its dependents rebuild, which is what would
have happened anyway. A new linux-headers *version* rebuilds what uses the
headers; above that, only what came out different.

**Interfaces.** The record also holds `interface`: the same hash as
`output`, except that each shared library in `/usr/lib` counts as its soname
and its exported symbols (with sizes for data), not its code. In a build root,
the packages a build *links against* count by interface, and the *tools* it
runs (its `hostdeps`, and what they need) by their whole output, since a
changed compiler changes what it makes. So a fix inside a library's code
rebuilds the library and nothing that links against it; a new export, a
changed header or a new compiler rebuilds the dependents. A symbol's version
(`name@@VERSION`) is part of it.

**Release bumps.** A package rebuilt because its build root changed is
compared with what its last build produced, before it is published. If it
came out identical (a new build tool, a dependency's change that does not
reach this package's files), nothing is published: the package in `repo/` and
its version stay, and only the record learns the new build root. If it came out
different, apk upgrades installed systems only when the version goes up, so
dkbuild writes the next `release` into the recipe (`release = 3` becomes
`release = 4`), as Alpine and Chimera bump `pkgrel` for a rebuild, publishes
the package as that release, and says so; the bump is committed like any
other change, so the history shows which packages changed and why. The old
package files stay in `repo/` until `dkbuild prune`. Only the recipe's own
`release` line changes, and only if the recipe, patches and files are as they
were when the build started: edited meanwhile, the run reports it instead of
recording the edit as built. A package's files are put in place together, with
its record written last.

### 7.3 Build roots, stage 0 and `repo/`

Two kinds of build root exist in the design, matching the stages of 9.2. Only
stage 1 is implemented: `src/build.zig` requires `rootfs/dkrescue`, and
nothing populates a build root with `apk add`. Every build today is a stage 1
build, and 7 step 2 describes it.

- **Stage 1 (bootstrap):** the build machine is the **DKRescue image** (9.2),
  not a root assembled by apk. Its root filesystem is the read-only lower
  layer of the build root (7.1); the build writes to a throwaway layer on top.
  It has a complete toolchain but **no apk database**, so there is nothing for
  apk's solver to work with, and the recipe's `hostdeps` and `builddeps` are
  **not installed**: they are whatever DKRescue already provides, and a
  forgotten dependency is *not* caught in stage 1. Packages this tree built
  earlier are laid over the image with `apk extract --force-overwrite`
  (`--keys-dir keys/`: every signature is checked, dependencies are not, and
  files of the image are replaced, which is the point). Those are the packages
  providing the recipe's dependencies and what they need to build and run (their
  own `builddeps` and `rundeps`, and the `depends` of a subpackage that is
  asked for by name). Of each, the package's `-libs`, `-static` and, for a
  dependency on the bare name, `-devel` are laid too where they exist, and
  what such a `-static` lists in its `depends` (llvm-static: `libunwind.a` is
  in llvm-libcxx-static).
  `checkdeps` are added when the check runs. A direct dependency that has a
  recipe but is not in `repo/` makes the recipe "skipped". *Tried first and
  dropped:* describing the image
  to apk as one package that provides its `so:`/`cmd:` names, then `apk add`.
  A versioned provide makes a package the only owner of that name, and an
  unversioned one still conflicts with a package that provides it versioned
  (apk-package(5)), so installing our own `pkgconf` over the image's failed.
- **Stage 2 (implemented 2026-12-05 as `--stage2`, opt-in):** the lower layer is `rootfs/stage2`, made from `images/stage2-root.toml` (the base build
  set only, with an apk database), and the recipe's `hostdeps`, `builddeps` (and `checkdeps` when the check runs) are installed into the build layer with
  `apk add` from `repo/` alone (no network, signatures checked, dependencies solved, install scripts run). A forgotten dependency fails the build
  (`tests/forgotten-dep.sh`). Not done: `selfhost` recipes (refused), a comparison with stage 1, recording the base image's version.
- **Stage 2 as the default, and everything after (Planned):** the root is
  populated by apk from
  `repo/` only: the base build set (`base-devel`) plus the recipe's declared
  dependencies and nothing else. This is where "a forgotten dependency fails
  the build" (section 1) is enforced.

There is no other distribution's repository in either; `repo/` is the only
source of packages.

### 7.4 Dependency stores

Go modules, Rust crates, Zig packages and the other languages' packages are
shared between packages: each is downloaded once and kept once, however many
packages use it. Every store is a directory in `cache/`, bound read-only into
the build under `/dkdeps/`:

| Store | Option | Bound as |
|---|---|---|
| `cache/crates/` | `cargodeps` | `/dkdeps/crates` |
| `cache/zigpkg/` | `zigdeps` | `/dkdeps/zig` |
| `cache/gomod/` | `godeps` | `/dkdeps/go` |
| `cache/npm/` | `npmdeps` | `/dkdeps/npm` |
| `cache/maven/` | `gradledeps`, `mavendeps` | `/dkdeps/maven` |
| `cache/nuget/` | `nugetdeps` | `/dkdeps/nuget` |
| `cache/gems/` | `gemdeps` | `/dkdeps/gems` |
| `cache/hackage/` | `hackagedeps` | `/dkdeps/hackage` |
| `cache/python/` | `pydeps` | `/dkdeps/python` |
| `cache/pub/` | `pubdeps` | not bound: unpacked into `.dkpub` in the source tree |
| `cache/snapshots/` | `snapshot:` sources | work directories and logs of fetch (5.3), not used in a build |

| Where | What |
|---|---|
| `cache/cargo-home/`, `cache/zig-global/` | cargo's and zig's download caches, so nothing is downloaded twice |
| `cache/crates/<dir>-<hash>/` | one vendored crate: `cargo vendor`'s directory, named by the first 16 hex digits of the sha256 of its `.cargo-checksum.json` (which lists every file's checksum) |
| `cache/zigpkg/<name>/` | one Zig package, under the hash name Zig gives it |
| `cache/gomod/` | Go's module cache (`GOMODCACHE`): the module zips, checked against `go.sum` when downloaded, and their unpacked trees |
| `cache/{cargodeps,zigdeps,godeps}/<sha256>.list` | what one source tarball uses; written last, so its presence means the fetch is complete. `cargodeps/<sha256>.config.toml` is the `.cargo/config.toml` for it. The other options keep lists the same way, in `cache/<option>/` |
| `cache/gemsums/` | the sha256 recorded at the first fetch of a gem that comes from a GitHub revision; later fetches must match it |

npm packages (`npmdeps`) are kept in npm's own cache layout,
`cache/npm/content-v2/<algorithm>/<hex>`, named by the integrity hash of
the lockfiles that use them, and `cache/npmdeps/<sha256>.list` lists them.
The fetch reads every `package-lock.json` outside `node_modules` in the
unpacked sources, and any `files/package-lock.json` or
`files/*.package-lock.json` of the recipe, as JSON
(nothing from a package runs), downloads what the store lacks and checks
each tarball against its hash. In the build, `npm-offline.js` (embedded in
dkbuild) gives a private npm cache the store as its content and an index
entry for each tarball URL, as npm's fetcher looks them up; `npm ci` then
installs with `npm_config_offline`, checking every tarball again. A lockfile
entry with a URL and no integrity hash is an error, and a `yarn.lock` is not
read directly (below). pnpm-lock.yaml (lockfile v9)
files are read too: their packages go into the same store, and the build
serves the store to pnpm as a registry on 127.0.0.1 (`pnpm-registry.js`;
the sandbox's loopback interface is up), so `pnpm install --frozen-lockfile`
works offline.

yarn: a yarn 1 lockfile has URLs and integrity hashes, a yarn 2+ (berry)
one has neither (its checksums are of yarn's own zips). `dkbuild yarn-lock
<yarn.lock> -o files/yarn.package-lock.json` writes a package-lock.json
shaped list for either: yarn 1's entries copied, berry's `npm:`
resolutions with the tarball URL and integrity from the npm registry's
metadata (read once, there; workspace/link/patch entries skipped, git and
URL resolutions refused). The fetch fills the npm store from it like any
recipe lockfile; in the build the store is served on 127.0.0.1 as for pnpm,
and the `YARN_*` environment points yarn 2+ at it (private cache, no
telemetry, zip checksums not compared since the tarballs were checked at
fetch), for an offline `yarn install --immutable`. Such a recipe also needs the
`yarnberry` option (5.4).

Haskell (`hackagedeps`): Haskell projects keep no lockfile with checksums,
and Hackage lets authors revise a released package's `.cabal`, so the recipe
keeps the pinned list itself: `files/hackage.lock`, one line per package,
`<name> <version> <tarball sha256> <revision> <revised .cabal sha256 or ->`.
`dkbuild hackage-lock <freeze file> -o files/hackage.lock` writes it from a
`cabal freeze` file or Stackage's cabal.config (newest revision of each
package; GHC's own packages left out). The fetch downloads what
`cache/hackage/` lacks (`<name>-<version>.tar.gz`,
`<name>-<version>-r<n>.cabal`) and checks each file against the lock;
`cache/hackagedeps/<lock sha256>.list` marks it complete. The build gets
`.dkhackage/` in the source's top directory, a cabal `file+noindex`
repository of links into the store (`/dkdeps/hackage`) with each revision's
`.cabal` beside its tarball (cabal-install reads it instead of the
tarball's), and `CABAL_DIR=/tmp/cabal` whose config makes it the only
repository (cabal's own `offline: True` is not set: it makes cabal refuse a local repository); `$DKBUILD_HACKAGE` names it for builds that unpack the
tarballs themselves (Setup.hs). Not pruned yet.

Python (`pydeps`): the recipe keeps `files/python.lock`, one line per file,
`<name> <version> <sha256> <https url>`. `dkbuild python-lock <input> -o
files/python.lock` writes it from a `uv.lock`, a PEP 751 `pylock.toml`, or
requirements pinned with `==` (pip-compile, `pip freeze`, poetry export; the
sha256s then come from PyPI): for each package the pure-Python wheel
(`py3-none-any`) when there is one, as it holds the same Python files as the
source, otherwise the source distribution, which the build compiles; a
package with neither (Windows/macOS-only) is left out, as are lines whose
markers name another system. Each sdist's line is followed by a comment
with its `build-system.requires` (read from its pyproject.toml), because
the build runs without build isolation: those tools must be hostdeps or in
the lock. The fetch downloads what `cache/python/` lacks (each file under
its URL's name, checked against the lock; a stored file with a different
sha256 is an error); `cache/pydeps/<lock sha256>.list` marks it complete.
The build gets `.dkpython/` (links into `/dkdeps/python`) and an environment
that makes it pip's and uv's only source, offline, without build isolation
(`PIP_NO_INDEX`, `PIP_FIND_LINKS`, `UV_OFFLINE`, `UV_FIND_LINKS`, ...);
`$DKBUILD_PYTHON` names it. Not pruned yet.

Gradle (`gradledeps`) has no lockfile to read, so its dependencies are
found by letting Gradle resolve them: the first build of a source runs the
recipe's own Gradle (a `gradle-<version>-bin.zip` source) in its build root,
with the network for that one step, with an init script that resolves every
configuration of every project (`gradle-resolve.gradle`; the root project of
each build waits for its subprojects and the top build for its included builds,
`includeBuild`, which a task name alone does not reach), on a copy of the
source with the recipe's patches applied (so a change to the Gradle files
belongs in a patch, not in `setup`, which runs later); a configuration that
cannot be resolved fails the step, so no partial list is kept. Gradle's
native integration (file events, file-system watching) is turned off in both
steps (`org.gradle.native=false`, `org.gradle.vfs.watch=false`): its helper
libraries are glibc builds. What Gradle
downloaded is copied into `cache/maven/`, a plain Maven repository
(`<group>/<artifact>/<version>/<file>` with `.sha1` and `.sha256` files;
released versions never change, so it is shared), and
`cache/gradledeps/<sha256>.list` lists it. The build steps get `gradle` on
PATH as a wrapper that always runs `--offline` with `gradle-offline.gradle`,
which replaces every repository of the build and its plugins with the
read-only store. Tested outside dkbuild with Gradle 9.9.0 (a project with
Maven Central and plugin-portal dependencies built offline from the
store). `openjdk` 17, 21 and 25 are packaged, and recipes with this option
have been built (geogebra among them).

Maven (`mavendeps`): the recipe's `restore` step is whatever makes Maven
download what the build will need, typically the build itself with the tests off
(`mvn -DskipTests -Dmaven.javadoc.skip=true package`; a `dependency:go-offline`
alone misses plugin dependencies). It runs in the build root on a copy of the
source with the recipe's patches applied, with `mvn` as a wrapper that gives
Maven a private local repository (`/tmp/m2-restore`, so everything is downloaded,
none of it taken from elsewhere). `maven-store.sh` copies that repository into
`cache/maven/` (Maven's repository layout, `.sha1` and `.sha256` beside each file;
the bookkeeping files of a local repository are left out and the repository
metadata `maven-metadata-<id>.xml` is kept as `maven-metadata.xml`). The build's
`mvn` wrapper uses a settings file whose only mirror (of `*`) is
`file:///dkdeps/maven`, so every plugin, parent POM and dependency comes from the
store, and a build that needs something the restore did not fetch fails instead of
reaching the network. No recipe in the tree uses `mavendeps` yet.

The build binds the stores read-only into the sandbox (the table above) and lays `vendor/`
(for Rust, and `vendor/cache` for gems), `zig-pkg/`, `.dkpub`, `.dkhackage` and `.dkpython` into the source
tree as symbolic links to the entries its list names, so nothing is copied and
no build can change a store. Go reads its module cache directly. Cargo checks
every crate against its `.cargo-checksum.json` as it builds. Which entries a
package uses doesn't feed the rebuild hashes: they follow from the source
tarball (its lock files), whose checksum does.

A dependency list is named by the source tarball's sha256 and, when more than
the source decides what is downloaded (the recipe's patches, a lock it keeps,
its `restore` step), a hash of that too: editing one fetches again. Vendoring
runs nothing the source names (cargo gets only the source's settings that choose
crates), accepts only https URLs, plain names and paths from lock files, and
files a crate or Zig package in the shared store under a name its whole contents
give. A `restore` step, which runs upstream code with the network, writes into an
empty staging directory: dkbuild adds from it what the store lacks, changes
nothing the store has, and merges Maven's metadata.

`dkbuild prune` removes the Rust, Zig, Go and gem lists of source tarballs no
recipe uses any more and then every crate, Zig package and gem no remaining
list names. It also empties
cargo's regenerable copies in `cache/cargo-home/` (`registry/src`, `git/checkouts`:
hundreds of thousands of small files that cargo extracts again from the `.crate`
archives and `git/db` when a vendor needs them). Go's module
cache is not pruned (`go clean -modcache` empties it), and neither are the npm,
Maven, NuGet, Dart, Haskell and Python stores. It refuses to run
while a fetch or a build does, and removes nothing while any recipe fails to
load. A Rust or Zig dependency tarball made by an older dkbuild
(`<sha256>.tar`) is moved into the stores at the next fetch, offline.

## 8. Images

```toml
# images/fenriros.toml
name     = "fenriros"
arch     = "x86_64"
hostname = "fenriros"
packages = [
    "base", "base-net", "linux",
    "systemd-boot", # UEFI installs (6.1)
    "firmware-linux-amdgpu", "firmware-linux-amd-ucode",
    "desktop-dkde", "desktop-hyprland",
    # ... and the applications the machine's owner uses
]
exclude  = ["*-devel", "*-doc", "*-static"]
services = ["udevd", "udev-trigger", "udev-settle", "modules", "dhcpcd", "syslogd", "seatd", "dbus"]
output   = ["tar"]

[[users]]
name     = "dakota"
groups   = ["wheel", "video", "render", "audio", "input"]
password = "locked"
```

Keys: `name`, `packages` and `output` are required. Optional: `arch` (default
`x86_64`), `exclude`, `unwanted`, `repositories`, `services`, `[[users]]`
(`name`, `groups`, `password`, `shell`, default `/bin/bash`), `hostname`
(default `fenriros`), `label`, `autologin`, `session`, `issue`, `console`,
`login`, `seat`, and for spins `sources`, `overlay`, `customize`
(docs/custom-images.md: packages from other repositories, downloaded only by
`dkbuild image --fetch`, so making an image stays offline; files copied over the
root; commands run in it; `dkbuild image --chroot` for a shell in it before it
is packed; `dkbuild image --test` runs dktest over it first, and a failure stops
the image). Any other key is an error. Names are checked to be plain
words, `autologin` must name one of the `[[users]]`, `login = "greetd"` with
`autologin` needs a `session`, and the `iso` output needs `live-initramfs` in
`packages`.

The images in `images/` today:

| File | Makes |
|---|---|
| `fenriros.toml` | the dkde system for installed disks (the flagship), as a root tarball (`tar`) |
| `buildpc.toml` | the build machine's own system, as a root tarball (`tar`); the example above (it was `fenriros.toml` until 2026-12-05) |
| `base.toml` | `iso` and `tar`: a command-line live system for any x86_64 PC, BIOS or UEFI, every firmware group included |
| `dkde.toml` | `iso`: the system of `fenriros.toml` plus the live-disc parts; boots to the DKDE desktop through greetd (`login = "greetd"`) |
| `rescue.toml` | `iso`: FenrirOS Rescue, DKRescue's successor, for repairing, imaging and recovering disks |
| `dkde-devel.toml` | `iso`: the public development ISO: the `dkde.toml` system without the office suite, media player and mail, plus `base-devel`, gcc, qemu (with the UEFI firmware and input tools the ISO tests use) and the Intel and Nouveau X11 drivers (every public ISO has ZFS) (`seat = "elogind"`) |
| `uj.toml` | `iso`: PRIVATE, the ISO for Uncle John: the former, much larger `dkde-devel.toml` (media and library lists, claude-code, the rescue tools, the video drivers of his machines, the LAN repository). Not published |
| `hyprland.toml` | `iso`: a live system that boots to Hyprland with the ML4W dotfiles through greetd |
| `lxqt.toml`, `kde.toml`, `lomiri.toml`, `cosmic.toml` | `iso`: the same base system and applications with LXQt, KDE Plasma, Lomiri or COSMIC (`cosmic.toml` needs `desktop-cosmic`) |
| `dkinstall-test.toml` | `iso`: a small live system for testing dkinstaller in QEMU; not for users |
| `container.toml`, `container-build.toml` | a root tarball for `podman import`, `docker import` or nspawn; the second with a toolchain |
| `repo.toml`, `source.toml` | not images: sets for `dkbuild discs` (below) |

Every image gets `/etc/apk/repositories`: the lines of its optional `repositories = [...]` key
(a path to a `Packages.adb` or a URL, active), then a comment block that explains how to use
a repository disc, ending in a commented-out `#@cdrom /mnt/cdrom/data/apks/<arch>/Packages.adb`
(mount the disc at `/mnt/cdrom`, uncomment, `apk update`; the `@cdrom` tag keeps the disc to
`apk add name@cdrom`, removing it makes the disc an ordinary source).

`unwanted = ["dhcpcd"]` keeps packages out of the image even as dependencies: each is
passed to `apk add` as `!name`, so if something in the image requires one, apk stops with a
conflict instead of installing it (`exclude` only checks the names in `packages`). A
package may not be in both lists.

Optional keys: `autologin = "user"` (that user logs in on tty1 at boot),
`session = "dkde-session"` (the command tty1 runs), `issue = """..."""` (the
text of `/etc/issue`, which agetty and dkconsole print before `login:`), and
`console = "agetty"` (default) or `"dkconsole"`. With `dkconsole` the image gets
the package and, on tty2 to tty6 (`console_first` and `console_vts` narrow the
range), links dkconsole's services `dktty2`.. into `boot.d` in place of the agetty
services `tty2`.. (`dinit-services` 1-r19 or later, which starts only tty1 by
itself). tty1 and the serial console stay on agetty, so there is always a plain
login (dkconsole also hands a VT to agetty by itself when it cannot start or
crashes three times), and the autologin console is unaffected. Service files are
not edited, so the installer's list and the installed system match the live disc.

`login = "console"` (default) or `"greetd"`. With `greetd` the graphical login
is the greetd package (the DKDE greeter) rather than tty1: `autologin` and
`session` no longer touch tty1 or `.profile`; they become greetd's
`[initial_session]` in `/etc/greetd/config.toml` (that user's first session
after boot, started without a password, running `session`; `session` is then
required with `autologin`). After a logout the greeter asks for a login. If any
user's password is `"empty"` the image writes `/etc/pam.d/greetd` from the
package's `/usr/lib/pam.d/greetd` with `nullok` on the pam_unix auth line, so
that user can log in with nothing typed (the package's file has no `nullok`).
The image still lists the `greetd` service (and `networkmanager`, `dbus`,
`seatd` or `elogind`) in `services`; greetd uses vt 7, so the tty1-tty6 gettys
stay.

`seat = "seatd"` (default) or `"elogind"`: what gives the graphical session its
seat. greetd's service starts after seatd and elogind but starts neither, so with
`login = "greetd"` the seat's service must be in `services` (the image is refused
otherwise), and only that one: the two fight over the seat. With `elogind`,
greetd's PAM file gets `pam_elogind`, which registers the login session; the
`elogind` package still has to be listed. On an installed system dksysconf's
`seat-choice` task switches between them (`/etc/dksysconf/seat`).

`dkbuild image images/fenriros.toml` (src/image.zig), in the sandbox on the
build machine, as uid 0 of a user namespace. The image is made in
`out/.<name>.new/` and replaces `out/<name>/` only when it succeeds; after a
failed run the old one stays and the log is `out/<name>-failed.log`:

1. `apk add --root <rootfs> --arch <arch> --initdb` with the package list
   from the local repository (`repo/<arch>/Packages.adb`, trusting `keys/`).
   No package in the list may match an `exclude` pattern; what they depend on
   is installed whatever its name.
2. Writes `/etc/hostname` and `/etc/apk/repositories`, enables the services
   listed (links in `/etc/dinit.d/boot.d`) and creates the users (`useradd -R`). A user's
   `password` is `"locked"` (the default: set it when installing), `"empty"`,
   or a crypt(3) hash.
3. Produces what `output` asks for: `rootfs` (the directory), `tar`
   (`<name>.tar.zst`, root-owned: the way onto a disk, docs/install.md),
   `squashfs` (`<name>.sfs`) and `iso` (below). The archives are made inside
   the sandbox so they record root ownership; on the host the files belong to
   the calling user.

**The `iso` output** (implemented) is a hybrid BIOS and UEFI live image
booted by dklilo, made with `xorriso`: the kernel and an initramfs in the
ISO 9660 part, the root as a squashfs (`live/rootfs.sfs`, with `rootfs.size`
for the installer) that the live init mounts under a RAM overlay. It needs
The boot menu has four entries: the default, `-safe` (`nomodeset`), `-toram`
(the system image is copied into RAM and the medium let go; with too little
free memory, or a failed copy, it boots from the medium as usual) and
`-serial`. It needs
Every ISO says which build it is, whatever its file or USB stick is called: `/etc/fenriros-image` in the live system
and `live/image.info` on the disc hold the image's name, the build time (`BUILT=YYYYMMDD-HHMM`, the build machine's
time zone) and the build ID (below). To report a problem, give that file (`cat /etc/fenriros-image`).

With `--date`, once the image has succeeded, its ISO is also kept as `out/archive/FenrirOS-v<release>-<name>-<BUILT>.iso` (`<release>` is the first line of the file `RELEASE` at the top of the tree, `0` without one: FenrirOS has no 1.0 yet), with
`.sha256` and the image's log beside it. Later builds replace `out/<name>/` and leave `out/archive/` alone. The kept
ISO is a hard link (a copy where links do not work), nothing there is written over (a second one of the same minute
gets `-2`), and nothing there is ever removed by dkbuild: delete old ones by hand. No image may be named `archive`.

Each ISO gets a new random ID, in `live/build.id` and as `fenriros.build=` on
every boot entry. The live init boots only a system image with that ID: from a
disc with the label, or, if none has appeared after 15 seconds, from an `.iso`
file of that label found on a partition (Ventoy and the like), which stays
mounted read-only while the system runs from it. Partitions looked into and
not used are let go again. An image of another build is never booted. It needs
`live-initramfs` (the live init's initramfs) in `packages`, a kernel, and
`dklilo` among what gets installed: the boot loader written to the disc is
the **image's own** `/usr/sbin/dklilo`, never the build machine's;
`label` (default: the name in capitals, at most 32 characters) is the volume
label the live init looks for on the kernel command line. The live images
carry `dkinstaller` (the installer). `tests/qemu-iso.sh` boots a built ISO in
QEMU on BIOS and on UEFI.

**Package and source discs.** With no repository server, packages travel on
discs. `dkbuild discs [--media M] <file.toml>` (src/discs.zig) writes the set
described by a file with `kind`, `name`, `arch`, `media` and `label` into
`out/<name>/`: `kind = "repo"` (`images/repo.toml`) is a **repository
ISO** of every current package, as `apks/<arch>/` with the signed
`Packages.adb` and the public key, the way Alpine's install media carry
theirs; `kind = "source"` (`images/source.toml`) is a **source ISO**:
every source tarball in the cache that a recipe names, every dependency store
and list in `cache/`, the dkbuild tree as a git bundle of what is committed, and
the stage 0 image (`dkrescue.iso` in the tree's root): meant to be enough to
rebuild the whole distribution offline, even after upstream downloads
disappear. Everything in `cache/` goes on except `sources/` (taken file by file,
as above), the download caches `cargo-home/` and `zig-global/`, and the
`snapshots/` work directories: what is left out is named, not what goes on, so a
new store cannot be forgotten (`source_skip`, `src/discs.zig`). It holds only
what has been fetched; the Gradle, Maven and NuGet stores are filled by a
recipe's first build. `cache/`, `repo/<arch>/` and `dkrescue.iso` may be links
to another disk. **Not tested:** a source disc of the whole tree, and an offline
rebuild from one. `media` is `usb` (one image, for a stick or
Ventoy) or `cd`, `dvd`, `dvd-dl`, `bd25`, `bd50`, `bd100` (a numbered set of
discs of that size); `--media` overrides it. A repository set stops when a
recipe has only older packages in `repo/`, and so would be missing from it;
`unbuilt = "skip"` in the set's file makes it without them, naming them. Every disc carries a `MANIFEST`
(signed with the repository key; a repository set needs the key), the public
keys and `import.sh`, which copies one disc into a directory and checks it. It
accepts a set only if the `MANIFEST` is signed by a key the machine already
trusts (`/etc/apk/keys`, or `DKBUILD_TRUSTED_KEYS`): the keys on a disc show
only that it is undamaged, as whoever made it chose them. A
file too large for the space left is cut across discs and joined there. A recipe with the option
`!repo-iso` (5.4) is left out of a repository set, and a package that
depends on a left-out one is an error. A machine mounts a repository disc and
adds `<mount>/data/apks/<arch>/Packages.adb` to `/etc/apk/repositories` (tagged,
`@cdrom ...`, to use it only on request); a newer disc and `apk upgrade`
update it, and rebuilt packages are seen because rebuilds bump the release
(7.2). It also restores any installed system. **The private signing key is on
neither**; it is backed up separately, encrypted and offline. There is no
`iso_repo` image key: a list of packages on the install ISO itself is not
implemented (**OPEN**: the live images carry no repository).

Meta-packages (`options = ["meta"]`) keep image lists short: `base` (boots to
a login prompt with apk working), `base-net` (dhcpcd, OpenSSH and its server,
curl, ca-certificates), `base-devel` (the build tools), `desktop-dkde`,
`desktop-hyprland`, `desktop-plasma` and `rescue-tools`.

## 9. Bootstrap and the base system

### 9.1 What the base system is

`base` is the smallest FenrirOS that gives a working command line and a
working apk: it boots, you log in on a text console, and `apk add` works. It is
what the DKRescue base-system post builds, without the parts a rescue disc
needed and an installed system doesn't. It has no desktop, no compiler and no
documentation. Three meta-packages describe the sets:

| Meta-package | Holds | Why separate |
|---|---|---|
| `base` | what runs the system (below) | An image installs this and nothing else. |
| `base-devel` | the toolchain and every build tool | A build root is `base-devel` plus a recipe's own dependencies (stage 2, **planned**: 7.3; today `base-devel` is an installable set, and stage 1 builds on the DKRescue root). |
| `base-net` | dhcpcd, OpenSSH and its server, curl, ca-certificates | Networking is a choice, not a need (DKRescue's CONSTRAINTS: every service earns its place). The `dkde` image leaves it out: it pulls dhcpcd, and NetworkManager does the DHCP there. |

`base` is a meta-package (`packages/b/base/package.toml`); its `rundeps` are
the list below. The libraries the programs link come in as their dependencies
and are not listed. `base` contains:

- **No kernel:** the image chooses it (`linux`, with `linux-headers` only in
  `base-devel`), so a container or a different kernel flavor need not carry
  one.
- **C library:** `musl`; the libraries the base programs link (zlib, xz,
  zstd, bzip2, lz4, ncurses, readline, libcap, attr, acl, expat, OpenSSL,
  libelf and the musl compatibility libraries) arrive by the scans (5.6).
- **Shells:** dash is `/bin/sh` (scripts, and the fallback); bash is every
  user's login shell, root's too (`/etc/default/useradd`, `dkbuild image`),
  with bash-completion. dksh (experimental) is a separate package, `dksh`, not
  installed by default.
- **Editors:** msedit (the default `EDITOR`/`VISUAL`, set in `/etc/profile`)
  and vim. A user picks their own in `~/.profile`.
- **The user's environment:** `/etc/profile` (PATH, umask 022, `PAGER=less`,
  `LESS=-R`, `EDITOR`, then `/usr/lib/profile.d` and `/etc/profile.d`) for
  login shells; `/etc/shrc` (aliases with color, the prompt) for every
  interactive shell, read by dash through `$ENV` and by bash through
  `~/.bashrc`. `/etc/skel` has `.profile` (`~/.local/bin` first on PATH),
  `.shrc`, `.bashrc`, `.bash_profile` and `~/.local/bin`.
- **GNU userland:** coreutils, findutils, grep, sed, gawk, diffutils, tar,
  gzip, xz, less, file, which, with the compression tools. DKRescue built
  its repair programs static, as on musl that is cheap and safe: of these,
  `bash`, `dash` and `which` carry the `static` option, and `dinit` links
  static in its own recipe, so a damaged `/usr/lib` cannot take the shell, `/bin/sh`
  and init with it. The other programs are dynamic: they ship their `-static`
  libraries like every package (5.7), nothing more.
- **System tools:** util-linux, e2fsprogs, dosfstools, kmod, eudev, shadow,
  sudo, kbd, procps, psmisc, iproute2, sysklogd, sd-tools (sysusers and
  tmpfiles, which the triggers of 5.2 run), tzdb, ca-certificates.
- **Documentation:** dkman (`man`), man-pages and man-pages-posix.
- **Init:** dinit, `dinit-services` (the service files: a getty per
  console, dbus, dhcpcd, seatd, syslogd, `rcboot`, ...) and `base-files`
  (the directory layout, `/etc/passwd`, `group`, `os-release`, `fstab`,
  `services` and `protocols` from iana-etc). Both were taken over from the
  DKRescue image.
- **Package management:** apk-tools.
- **Not in `base`:** dklilo (the live ISOs and installs add it), dksh
  (experimental), dkinstaller (the live image, 8) and `dkconsole`, the login
  console that replaces agetty (0.2.0; an image selects it with
  `console = "dkconsole"`, 8).

`base-devel` contains: LLVM (`llvm`, `llvm-clang`, `llvm-lld`), `zig` (a
build-time system Zig, see below), `rust` and `rust-src`, `bindgen` and
`cbindgen`, GNU `binutils`, `nasm` and `yasm`, `musl-devel` and
`linux-headers`, CMake, Ninja, Meson, SCons, Autoconf, Automake, Libtool, m4,
pkgconf, GNU make, Bison, Flex, gperf, gettext, texinfo, gawk, patch, bc,
diffutils, findutils, git, cpio, rsync, elfutils, OpenSSL, Python, Perl, gdb,
lldb and strace. Python and Perl are build tools, not part of `base`. `gcc` is
a separate package, not in `base-devel` (3).

**The `zig` package** is there to build the repository's Zig programs, as
Debian ships a Rust only to build its own packages. It is not a recommendation
for writing Zig: the language still changes between releases, so users are
pointed to zvm, anyzig and similar tools, and the package's README says so.
Its version follows what the Zig packages need (dklilo 0.0.3 requires 0.17.1,
so the image's 0.17.0 is too old). The recipe builds Zig 0.17.1 from source
with CMake against `llvm22` (an earlier revision repackaged the official
binary; this replaced it). The name stays `zig`.

Every package has a reason to exist, stated in its recipe (a `# needed by:`
comment): nothing joins the tree because DKRescue had it.

### 9.2 Stages

dkbuild needs a build machine with a toolchain and apk. That machine is
**stage 0: the DKRescue image**, the hand-built system documented in the
DKRescue posts (`dkrescue.iso`, sha256 `b3929359…ea72`, the build that boots to a desktop on real hardware). Its `/live/rootfs.sfs` already has
LLVM 23 and compiler-rt, musl, Zig, Python, Perl, GNU make, CMake, Ninja,
Meson, bash, dinit, git, scdoc, `unshare`, `pivot_root` and apk-tools, which
is the list in the "build host" post (its `/usr/lib/clang/23` is that LLVM
23; the tree's own `llvm` is also 23, `llvm22` is what builds `zig`). No
hand-built stage 0 is left to do, and no other distribution's packages are
needed.

`dkbuild bootstrap-root <image>` (**implemented**) unpacks the image's root
filesystem into `rootfs/dkrescue/`, without privileges. It accepts the ISO
(reading `/live/rootfs.sfs` with `xorriso`), the squashfs itself (with
`unsquashfs`), or a root tarball (`dkrescue-bootstrap.tar.xz`), and tells them
apart by their magic bytes, not their names. The host needs `xorriso` (ISO
only), `unsquashfs` or `tar`, and `unshare`. Unpacking the 1.2 GB ISO took
about a minute and 4.2 GB of disk. Files end up owned by the current user,
which a user namespace that maps that user to root shows as root; device
nodes, setuid bits and file capabilities are not kept, and builds don't need
them. It then checks that `apk`, `clang`, `ld.lld`, `ld.mold`, `llvm-ar`, `make`, `sh`,
`sed`, `tar` and `xz` are present (a tool may be a symlink with an absolute
target, such as `zig -> /opt/zig-0.17.0/zig`, so links are not followed),
and that the root runs its own `apk` and `clang` from inside a user namespace
(`unshare --user --map-root-user chroot`). The private signing key never comes from the image: the
ISO is built without `home/builder` and `srv/dkbuild`.

1. **Stage 1** (implemented): build `base` and `base-devel` inside stage 0, as
   7.3 describes: DKRescue's root is the lower layer, `repo/` supplies the
   in-tree packages built so far. The `selfhost` option and `stage0deps` (5.4)
   cover a compiler that needs an earlier build of itself.
2. **Stage 2** (**Planned, not implemented**; there is no stage 2 or
   comparison code in `src/`): build both again with build roots populated from **`repo/`
   only**, and the base build set is `base-devel`. The stage 0 root still
   supplies the `apk` binary that populates the roots; it never supplies a
   package.
3. **Compare** (**Planned, not implemented**) the stage 1 and stage 2 packages: file lists, sizes, and the
   scans' `depends` and `provides`. Differences point to a package that
   depends on its build machine in a way it shouldn't. Byte-identical output
   is not required in v1.

After stage 2, nothing in the tree depends on DKRescue. Until then it does:
every build runs on `rootfs/dkrescue`.

**The vendor field.** The profiles' triples say `fenriros` from the start.
DKRescue's LLVM installs its runtime in the plain layout
(`usr/lib/clang/23/lib/linux/`, `libclang_rt.builtins-x86_64.a`), not under a
per-triple directory, so the vendor does not matter. **Tested** (clang 23.1.4
from the image, unprivileged user namespace): a C program built with
`--target=x86_64-fenriros-linux-musl`, with `x86_64-chimera-linux-musl` and
with `x86_64-dkrescue-linux-musl` (the image's own default) links with lld and
runs, dynamically and with `-static`. `profiles/bootstrap/` is not needed.

### 9.3 Build order

Each wave needs only the ones before it.

| Wave | Builds | Notes |
|---|---|---|
| 0 | `linux-headers` | `make LLVM=1 headers_install` |
| 1 | `musl`, `libatomic-chimera`, `llvm` (one build: clang, lld, compiler-rt, libunwind, libc++abi, libc++, shared `libLLVM`), `zig` | `llvm` is the longest build; it uses `jobs:` and `LLVM_PARALLEL_LINK_JOBS` for 8 GB machines. Its pieces become subpackages (5.7). |
| 2 | zlib, bzip2, xz, lz4, zstd, pkgconf, ncurses, readline, libffi, expat, OpenSSL, attr, acl, libcap, elfutils' libelf, argp-standalone, musl-fts, musl-obstack | The libraries everything else links. |
| 3 | m4, make, patch, file, gawk, bc, gperf, Flex, Bison, gettext, Perl, Python, CMake, Ninja, setuptools, Meson, Autoconf, Automake, Libtool, scdoc | Together with wave 1: `base-devel`. |
| 4 | coreutils, findutils, grep, sed, diffutils, tar, gzip, less, which, bash, dash, dksh | Static where 9.1 says so (`bash`, `dash`, `which`). `dksh` is not in `base`. |
| 5 | util-linux, e2fsprogs, kmod, eudev, shadow, kbd, procps, psmisc, iproute2, sysklogd, dinit, dinit services, `base-files`, `linux` | `linux` takes its configuration from the recipe's `files/`; the image, not `base`, picks the kernel. |
| 6 | apk-tools, dklilo, `dkconsole` | The Zig programs need `zig` (wave 1) and the Zig dependency fetch (`zigdeps`, 9.4). `dkconsole` is not in `base`. |
| meta | `base`, `base-devel`, `base-net` | Metapackages: no files, only dependencies. |

The order inside a wave is dkbuild's dependency order, not this table's.

### 9.4 What dkbuild still needs for this

Found by reading the DKRescue posts against what exists:

1. **Stage 2 build roots (not implemented).** Stage 1 is implemented: the DKRescue root is the
   lower layer of an overlay mounted inside the user namespace (7.1, 7.3; it
   works unprivileged on Linux 5.11 and newer, and `dkbuild doctor` checks
   it). Stage 2 must populate the root from `base-devel` and `repo/` only, with
   `/etc/apk/repositories` listing `repo/` alone. Until it exists the
   forgotten-dependency test (12) is skipped.
2. **Names across stages:** the recipes now say `sed`, the name in both
   DKRescue and FenrirOS (Chimera's was `gsed`, because its `sed` is BSD), and
   the `gsed` workarounds in `linux-headers` and `lvm2` are gone. If a build
   tool ever has different names in stage 1 and stage 2, a recipe needs a
   `provides` key or a per-stage name map. **OPEN**, but no recipe needs it.
3. ~~**Zig dependency fetch.**~~ **Implemented** as the generic option
   `zigdeps` (5.4, 7.4): `dkbuild fetch` runs `zig fetch` while the network is
   allowed, and the build uses `--system zig-pkg` offline (the `%zig_build`
   macro passes it). `dkconsole` and `dkde` use it.
4. ~~**Install scripts.**~~ **Implemented:** a file named after an apk script
   type (`pre-install`, `post-install`, `pre-upgrade`, `post-upgrade`,
   `pre-deinstall`, `post-deinstall`, `trigger`) in the recipe's `scripts/`
   directory is attached to the main package with `apk mkpkg --script`. They
   run inside the target root, so they use only what `base` provides. Tested
   with `tests/scripts.sh`.
5. **Setuid and file modes:** `su`, `passwd` and `sudo` need mode 4755 in the
   package. Packaging runs under the root mapping, so they should carry over,
   but nothing has checked it. Test with shadow.
6. **Directory modes:** the subpackage split recreates moved directories with
   default permissions (5.7); a package whose directory is `0700` loses that.
7. **Tests that need GNU tools:** many `check` steps need GNU coreutils.
   DKRescue's root has them (static), so stage 1 can already run those
   checks and the `!check` workarounds added for Chimera's BSD tools (zstd's
   `stat -c`) can go. Verify against DKRescue before removing them.
8. **Large builds on 8 GB:** LLVM needs `LLVM_PARALLEL_LINK_JOBS` and the
   `jobs:N` option; the build tool should print a memory warning rather than
   die silently.

### 9.5 Order of work and when B2 is done

1. Waves 0 and 1: the toolchain. This proves the heavy machinery (one big
   build, many subpackages, `zig`) before anything depends on it.
2. Waves 2 and 3: the libraries and build tools. `base-devel` exists.
3. Waves 4 to 6: the programs. `base` exists.
4. Stage 2, and the comparison (**Planned, not implemented**).

Status at the audit: steps 1 to 3 are done in stage 1 (the repository holds
the toolchain, `base`, `base-devel`, `base-net` and the desktops); step 4 has no
code.

**B2 is done when:** stage 1 and stage 2 of `base` and `base-devel` build on
x86_64; `apk add base` into an empty directory works from `repo/` alone; and
inside a namespace the installed root runs `apk --version`, `sh`, `ls` and
`dinit --version`. Booting it is B3.

## 10. Command line

| Command | Does |
|---|---|
| `dkbuild pkg <name>...` | Builds packages and their missing or out-of-date dependencies; also the named packages' `rundeps` and subpackage `depends`, transitively, and whatever else goes into the build root of anything it builds (what a build dependency needs to run). There is no `--arch`: it builds for `x86_64` (6) |
| `dkbuild world` | Builds every recipe that's out of date. `--dry-run` (also for `pkg`; implies `--keep-going`) prints the plan in build order with the reason for each package, the sources not yet fetched and the recipes edited without a release bump, and builds nothing; exit 0 when the run could start cleanly, 1 when something would stop it |
| `dkbuild fetch [<name>...]` | Only downloads and checks sources, vendors the dependency stores (7.4) and makes the snapshots (5.3) |
| `dkbuild check [<name>\|<file.toml>...]` | Checks recipes (all of them with no argument): fields, checksums present, patches exist, no unknown keys, no dependency cycles, and (all of them only) no two declared subpackages or recipes publishing one name. A dependency no recipe provides is allowed. A `.toml` file named directly is only parsed |
| `dkbuild graph <name>...` | Prints the build order for the packages. A dependency no recipe provides is an error here |
| `dkbuild outdated [--bump]` | Lists recipes whose own inputs changed since their last build without a new `release`; `--bump` raises it, changing that line alone (7.2) |
| `dkbuild discs [--media M] <file.toml>` | Writes a repository or source set as ISO images in `out/<name>/` (8) |
| `dkbuild import-cbuild [--out DIR] [--force] <template.py\|dir>...` | Converts Chimera cbuild templates into draft recipes (5.9); `--force` replaces drafts |
| `dkbuild doctor` | Checks the host (programs, namespaces, overlayfs, disk, key) and prints the fixes (3.1) |
| `dkbuild hackage-lock <freeze> [-o FILE]` | Writes a `hackagedeps` lock from a cabal freeze file (7.4) |
| `dkbuild python-lock <uv.lock\|pylock.toml\|requirements> [-o FILE]` | Writes a `pydeps` lock (7.4) |
| `dkbuild yarn-lock <yarn.lock> [-o FILE]` | Pins a yarn lockfile's packages for `npmdeps` (7.4) |
| `dkbuild upstream [--all] [--refresh] [--notify] [<name>...]` | Reports recipes with a newer upstream release, from each recipe's first source: `git ls-remote` tags for git hosts (GitHub, GitLab, Codeberg, kernel.org, ...), GNOME's cache.json, PyPI, crates.io, npm, MetaCPAN, SourceForge's RSS, and otherwise the HTTP directory listing (and versioned directories above it: KDE, X.org, GNU, ...). **Pre-releases are never reported** (the tree ships releases) unless `upstream.toml` opts a package in with `prerelease = true`: marked in words (alpha, beta, rc, dev, pre, preview, snapshot, nightly, test, canary), or, on git tags, listings, SourceForge and GNOME, in numbers (a part after the first that is 90-99 or 900-999 with no release among the nine below it, such as 2.4.99 after 2.4.4; not a series the recipe is already on, such as tcpdump 4.99.x). A pre-release flagged only on a forge's release page is not recognised (`ignore`). `upstream.toml` at the tree root also pins a series, gives another URL or regex, ignores versions, or skips a package, without touching recipes. `tests/upstream-rules.py` checks the version rules. Results are cached 12 hours in `work/upstream/`; `--all` lists what could not be checked; `--notify` sends a desktop notification (contrib/systemd has a daily user timer). Changes nothing |
| `dkbuild image [-v\|--verbose] [--date] <file>` | Builds an image (8); `--verbose` (`-v`) lists the packages asked for and shows the run as it happens (apk's `Installing <package>` lines, services, users, outputs); without it the run's output is only in `out/<name>/image.log`. `--date` (ISO images) also keeps the ISO as `out/archive/<name>-YYYYMMDD-HHMM.iso` with `.sha256` and `.log` (8) |
| `dkbuild bootstrap-root [--force] [--dest DIR] <image>` | Unpacks the stage 0 build machine and checks it (9.2) |
| `dkbuild prune [--dry-run] [--key FILE]` | Removes packages from `repo/` that their recipe no longer builds (older versions, dropped subpackages), once the recipe's present version is built, and rebuilds the index (signed with the key); also prunes the dependency stores (7.4). Packages no recipe provides are reported, not removed |
| `--tree DIR` | Before the command: use the recipe tree at `DIR` instead of the current directory |
| `-j N` | Parallel jobs per build (default: the number of CPUs) |
| `-P N` | Builds at once (default 1) |
| `--key FILE` | `pkg`, `world`, `prune`, `discs`: the private signing key (default `~/.config/dkbuild/signing.rsa`); for `discs` a file that is not there is an error, and no disc may carry this key or the default one |
| `--keep-root` | Keeps the build root after the build |
| `--no-check` | Skips every recipe's `check` step |
| `--twice` | Reproducibility check, off by default (it doubles the build time): every package the run builds is built a second time from a clean build root. If the two differ the package fails, the differing files are listed and nothing is published |
| `--keep-going` | A failure does not stop the run: what depends on it is skipped, the rest builds, and a recipe changed without a `release` bump is listed instead of stopping it (5.5) |
| `--force` | Builds a recipe whose own inputs changed without a `release` bump (7.2) |
| `--color=auto\|always\|never` | Colors in the progress lines (5.5) |
| `DKBUILD_FAST_WORK` | Environment: another directory for build roots, on a faster disk (5.5) |

`dkbuild shell <name>` (a shell in a prepared build root) is not implemented;
`--keep-root` keeps the root for a look afterwards.

One package builds at a time unless `-P N` asks for more; one at a time
suits an 8 GB machine better than several builds side by side. With `-P N`
(src/sched.zig), a build starts once every in-tree package its build root
unpacks from repo/ is built, each build gets the full `-j`, and a recipe with
`jobs:N` (the large ones: LLVM, Zig) runs alone. New packages are written
under a temporary name and renamed into place, and one build at a time rebuilds
the index, so no build sees half a package or half an index. What can be
decided up front (a new package or version, `--force`, a recipe changed without
a `release` bump) is settled before the first build starts; whether a changed
build root means a rebuild is decided when the package's turn comes (7.2).
`contrib/worldloop.sh` repeats `prune` and `world --keep-going` until a pass has
no failures (at most 17 passes); it is run as a systemd user unit (see its
header). **Later:** a real memory
budget instead of "heavy builds run alone".

## 11. Repository layout

One repository (`BearzRobotics/dkbuild`) holds the tool and the recipes. The
tool reads a tree (`--tree DIR`, default the current directory), so it can
build other trees too, but they are not kept in a separate repository.

```
build.zig
build.zig.zon
SPEC.md  README.md  LICENSE
src/              the tool: one file per concern; src/scripts/ holds the embedded scripts
packages/<character>/<name>/package.toml, patches/, files/, scripts/
profiles/x86_64.toml, aarch64.toml, riscv64.toml
images/           image files (8): fenriros, base, dkde, dkde-devel, uj, hyprland,
                  rescue, container, container-build, dkinstall-test; repo and
                  source for `dkbuild discs`
zig-pkg/          the committed copy of the toml-zig dependency
keys/             public signing keys (private keys never in the repository)
upstream.toml     overrides for `dkbuild upstream` (10)
tests/            end-to-end scripts, helper scripts and test trees (12)
docs/             roadmap.md, install.md, setup-ubuntu.md, handoff.md,
                  requests.md, other notes, decisions/ (design records), manpages/
tools/            gen-software-docs.sh (the software pages in docs/)
contrib/          worldloop.sh (10); systemd/, the user units that run
                  `dkbuild upstream --notify` daily
ai/AGENTS.md      notes for coding agents
```

`packages/` has one directory per first character of a package name: letters
`a` to `z` and the digits `0`, `3` and `7`. `src/` holds:

| Files | Does |
|---|---|
| `main.zig` | the commands (10) |
| `recipe.zig`, `tree.zig`, `macro.zig`, `profile.zig`, `cfg.zig` | recipe model and validation (reads TOML with `toml-zig` through the `cfg.zig` wrapper, which images and discs use too), the tree and its dependency graph, macros (5.5), target profiles and cross files (6.1) |
| `fetch.zig`, `inputs.zig`, `npmdeps.zig`, `pydeps.zig`, `hackagedeps.zig`, `gemdeps.zig`, `pubdeps.zig` | the fetch step and the dependency stores (7.4); the rebuild records and hashes (7.2) |
| `build.zig`, `sandbox.zig`, `scan.zig`, `split.zig`, `sched.zig` | the steps of 7, the sandbox (7.1), the scans (5.6), subpackage splitting (5.7), the scheduler (`-P`) |
| `image.zig`, `discs.zig`, `bootstrap.zig`, `doctor.zig`, `cbuild.zig`, `term.zig` | images (8) and discs, `bootstrap-root` (9.2), `doctor` (3.1), the Chimera importer (5.9), terminal colors |
| scripts embedded in the binary (all in `src/scripts/`) | `npm-offline.js`, `pnpm-registry.js`, `gradle-*.gradle`, `gradle-store.sh`, `maven-store.sh`, `nuget-store.sh`, `snapshot-*.sh` (5.3), `python-lock.py`, `hackage-lock.py`, `yarn-lock.py`, `upstream.py`, `discs-import.sh` |

apk is not wrapped in a module: `apk mkpkg`, `mkndx` and `add` are run as
programs.

Not in git (working directories): `cache/` (sources and dependency stores),
`repo/` (the packages and the index; there is one repository, `repo/<arch>/`),
`rootfs/` (the stage 0 root), `logs/`, `out/` (images and discs), `work/`
(build roots), `imported/` (the default output of
`import-cbuild`), and the author's `drafts/`, `wip/`, `dknotes/` and
`dkrescue.iso`. `repo/<arch>/`, `logs/<arch>/`, `cache/`, `work/`, `rootfs/` and
`out/` may be symbolic links to another disk (on the build machine they point
into `/mnt/dkbuild`; docs/handoff.md).

## 12. Testing

- **Unit tests:** `zig build test` (86 `test` blocks): recipe and profile validation
  (wrong types, unknown keys, bad checksums), macro expansion for each target,
  the generated cross and toolchain files, subpackage splitting, the ELF and
  pkg-config scans against fixture files, and also image and disc parsing, the
  rebuild records and interfaces (`inputs.zig`), the scheduler, the lockfile
  readers (npm, Python, Haskell, gems, Dart), the Chimera importer, the tree,
  the terminal colors, `doctor` and `bootstrap-root`.
- **End-to-end:** `tests/run-all.sh` runs the unit tests, builds, runs
  `dkbuild check` on the whole tree and then these scripts, in this order:
  `forgotten-dep`, `sandbox`, `chain`, `rebuild`, `scripts`, `repo-install`,
  `musl`, `import`, `parallel`. They need `rootfs/dkrescue` (run
  `dkbuild bootstrap-root` first) and the signing key. `chain`, `rebuild`,
  `parallel`, `sandbox` and `scripts` have their own small trees in
  `tests/trees/`; `rebuild` covers 7.2 (early cutoff, release bumps), `parallel`
  `-P`, `scripts` the install scripts (9.4), `repo-install` an offline `apk add`
  from `repo/`, `import` 5.9. `tests/lib.sh` and `tests/sandbox-probe.sh` are
  helpers.
- **Sandbox tests:** a build can't reach the network, can't see the build
  machine's processes or `/home`, and leaves no mount or process behind.
  (`tests/sandbox.sh`: a probe runs as a build step and checks the sandbox
  from the inside; the same probe must flag the host, or it proves nothing.)
- **End-to-end tests** use `dkdemo`, a tiny library built
  from a generated tarball through a `file://` source, so they need no
  download and no package from any repository can stand in for it.
- **A forgotten dependency fails** (`tests/forgotten-dep.sh`): a test recipe
  that uses zlib without declaring it must fail to build. **Skipped** (the
  script prints "skipped" and exits 0): stage 1 builds on the DKRescue root,
  which has zlib whether declared or not, so only stage 2 (7.3, **Planned,
  not implemented**) can fail it.
- **Booting an image:** `tests/qemu-iso.sh` boots a built live ISO in QEMU,
  on BIOS (SeaBIOS) and UEFI (OVMF), and waits for the login. It is not part
  of `run-all.sh`, and neither is `tests/qemu-pam.sh`, which exercises PAM on a
  booted live ISO.
- **The FenrirOS tree:** there is no automated script for `dkbuild world`,
  then `dkbuild image`, then the boot test; they are run by hand, and the live ISOs `base`, `rescue` and
  `dkde` have booted in QEMU.
- **Cross (Planned, not implemented):** the base set for `aarch64` builds, and
  its image boots in `qemu-system-aarch64` with UEFI firmware.

## 13. Milestones

Status as of 2026-11-25: 3188 recipes pass `dkbuild check`, and `repo/x86_64/`
holds about 6850 `.apk` files (subpackages counted). Not every recipe builds
yet (docs/handoff.md, docs/unbuildable.md). Three live ISOs (`base`, `rescue`,
`dkde`) have been built and booted in QEMU on BIOS and UEFI, and `dkde-devel`
on BIOS (docs/handoff.md).

### B0 — Recipes

**Done.**

- Recipe reader, validation, macros, profiles, `dkbuild check` and
  `dkbuild graph`.
- **Done when:** every recipe in a test tree validates or fails with a
  clear message, and the generated cross files are correct for all three
  targets. Every recipe in `packages/` passes `dkbuild check`; the cross
  files are unit-tested.

### B1 — Building natively

**Partly done:** native builds work and are the whole of what dkbuild does;
the forgotten-dependency half is not met.

- Fetch, sandbox, build steps, subpackages, scans, `apk mkpkg` and
  `apk mkndx`.
- **Done when:** zstd, lvm2 (with its patch) and seatd build into
  installable apk packages on x86_64 (**done**), and the forgotten-dependency
  test fails as it should (**not met:** the test is skipped until stage 2,
  12).
- ~~**Deferred:** dkde.~~ **Done:** `zig` is a package, the Zig dependencies are
  fetched during `dkbuild fetch` and used offline (`zigdeps`), and dkde,
  dkconsole and the GTK 4, Wayland and poppler stack all build.

### B2 — Bootstrap and the base system

**Partly done:** stage 1 only.

- Section 9: `base`, `base-devel` and `base-net`, built in two stages.
- **Done when:** stage 1 and stage 2 of `base` and `base-devel` build on
  x86_64, and `apk add base` into an empty root works from `repo/` alone
  (9.5). The desktop is a later milestone. Met so far: `base`, `base-devel` and
  `base-net` build in stage 1, and the live ISOs install `base` from `repo/` with
  `apk add`. Not met: stage 2 and the stage comparison (not implemented).

### B3 — Images

**Partly done.**

- Section 8.
- **Done when:** `dkbuild image images/fenriros.toml` produces an ISO that
  boots in QEMU on BIOS and UEFI, and passes CONSTRAINTS.md's checks. Met in
  part: the `iso` output exists and `base.toml`, `rescue.toml` and `dkde.toml`
  make ISOs that boot on both; `fenriros.toml` itself makes a root tarball
  (`output = ["tar"]`), and CONSTRAINTS.md's checks are not automated (the
  file is not in the repository).

### B4 — Cross

**Planned, not implemented** (6.2 to 6.4), aarch64 first. The profile and a
`zig cc` experiment exist; no `aarch64` package, base set or image has been
built.

- Sections 6.2 to 6.4, aarch64 first.
- **Done when:** the aarch64 base set and an aarch64 image build on an
  x86_64 machine, and the image boots in `qemu-system-aarch64`.

### B5 — riscv64

**Planned, not implemented.**

- **Done when:** as B4, for riscv64.

## 14. Open questions

1. ~~The real name.~~ **Decided:** `dkbuild`.
2. ~~Recipe format.~~ **Decided:** TOML, read with `toml-zig` (decision
   record `docs/decisions/0001-toml-recipes.md`). Earlier it was a YAML subset
   read by our own `src/yaml.zig` (zig-yaml had been tried and dropped: it
   needed patches for Zig 0.17.0 and had no `|` block scalars; the file no
   longer exists). Nothing reads
   YAML now (5.9: the Solus importer was dropped). Semantic errors (unknown key, wrong type)
   name the key but not the line, because `toml-zig` does not record key
   positions; syntax errors keep line and column. (The decision record's
   own status line still says "proposed"; it was implemented.)
3. ~~The apk-tools v3 version to pin, and how signing keys are kept and used.~~
   **Decided:** apk-tools 3.0.8 (`packages/a/apk-tools`); the public key is
   `keys/dkbuild-signing.rsa.pub`, the private key stays outside the
   repository (`~/.config/dkbuild/signing.rsa`, backed up encrypted and
   offline: docs/setup-ubuntu.md) and is on neither of the discs (8).
4. Bootloader for all architectures. **Answered for x86_64:** dklilo for the
   live ISOs (BIOS and UEFI), systemd-boot for installed UEFI systems (6.1).
   **Still OPEN:** installed BIOS machines, `aarch64` and `riscv64`.
5. qemu-user and `binfmt_misc` for native builds of other architectures
   (6.3). **OPEN:** nothing implemented; `qemu` is packaged as an ordinary
   package without a user-mode setup.
6. ~~DKRescue's posts.~~ **Decided:** DKRescue was a one-off. FenrirOS has its
   own documentation; the DKRescue posts stay as history. The DKRescue
   *image* is not history: it is stage 0 (9.2).
7. ~~The base system's contents and stages (9).~~ **Decided:** `/bin/sh` is
   **dash**; bash is the interactive shell; **dksh** is an experimental shell,
   packaged and installable but not the default. GNU userland, as in DKRescue
   (static where 9.1 says). The compiler is **not** in `base`; it is in
   `base-devel`, which build roots and a later "everything included" image
   install. The last sub-question, how a recipe names a build tool that has
   different names in stage 1 and stage 2 (9.4, item 2), is moot until stage 2
   exists; no recipe needs it, and `selfhost` with `stage0deps` (5.4) covers
   the first-build case.
8. ~~Stage 1 lower layer (7.3, 9.4 item 1).~~ **Decided:** an overlay in the
   user namespace. Stage 1 cannot catch a forgotten dependency; stage 2 does.
9. ~~Triple vendor (6.1, 9.2).~~ **Decided:** `fenriros`; DKRescue's LLVM
   builds and runs programs with any vendor (tested, 9.2). The profiles use
   it.
10. ~~The importer (5.9).~~ **Decided:** inside dkbuild (`src/cbuild.zig`); it
    translates only trivial calls and marks everything else for a person. Split
    it out only if something else needs the Python reader.
