# bun

Bun 1.5.0 (the JavaScript runtime, bundler, test runner and package manager) from source. Written 2026-12-21; nothing in
this recipe has been built (the first build will say what is wrong).
1.5.0 (2026-12-18) is the newest stable release; since 1.5 Bun is written in Rust (earlier ones in Zig, with their own
Zig fork), with C/C++ for JavaScriptCore and the bundled libraries.

What the build needs, and where it comes from (offline rule: every download is a `source` entry with a sha256):
 - A Bun, to run its code generators and bundler (scripts/build/tools.ts findBun). The first build uses the seed
   `bun-bootstrap` (upstream's 1.4.4 musl binary, the version CI pins; `stage0deps`); once a `bun` package is in
   repo/ the build runs on that (`selfhost`), as `rust` does on rust-bootstrap. Configure itself runs under node.
 - Rust nightly-2026-11-14 with -Zbuild-std (rust-toolchain.toml; its crates use `allocator_ext`, which the stable
   rust of this tree lacks): the package `rust-nightly` (a seed, for this purpose only). std's own crates come from
   rust-nightly's std-vendor/ and are put into the same vendored directory as Bun's crates (Cargo.lock, `cargodeps`).
 - JavaScriptCore: Bun's fork oven-sh/WebKit at the commit its WEBKIT_VERSION pins (scripts/build/deps/webkit.ts),
   built from source in Bun's own build graph (`release-local` profile, `BUN_WEBKIT_PATH`), not the prebuilt
   tarball from Bun's releases. GitHub refuses to make archives of that repository ("422: Content creation is
   blocked"), so the source is a dkbuild git snapshot of the commit.
 - The seven dependencies Bun fetches by commit (boringssl, highway, lol-html, ls-qpack, lsquic, rust-argon2,
   tinycc: scripts/build/deps/*.ts) and the Node.js headers (26.12.1, the pin; ABI 147): given to the build through
   its prefetch cache (BUN_BUILD_PREFETCH_DIR, by-url/<first 32 hex of sha256(url)>), which it checks against the
   sha256 it pins before using.
 - npm packages of the build scripts (esbuild, typescript, ...: 43 in bun.lock): `npmdeps` with files/package-lock.json,
   and likewise files/bun-error.package-lock.json and files/node-fallbacks.package-lock.json for the two other
   directories the build installs (packages/bun-error, src/node-fallbacks: 1 and 111 packages, each with its own
   bun.lock); each is a bun.lock translated by files/bunlock2npm.py (a port of Bun's own scripts/build/npm-ci.ts translation;
   `bunlock2npm.py <bun source dir> > package-lock.json`; redo it when bun.lock changes). The build runs with
   --package-manager=npm, so it runs `npm ci` itself, here offline.
 - ICU: the system's (icu-static); Bun links its own code for any ICU version when JSC is built locally.

Source edits (each followed by a grep):
 - scripts/build/flags.ts: on musl Bun links `-lstdc++ -lgcc` (GCC's C++ runtime, dynamically: upstream's musl build
   is built with GCC's headers). This system's C++ runtime is libc++ and clang defaults to it, so the objects are
   libc++ ones: link libc++, libc++abi and libunwind instead.
 - the Cargo configuration: Bun writes its own .cargo/config.toml (the linker per target) over the one the engine makes, so
   the source replacement for crates-io is kept in $CARGO_HOME/config.toml, pointing at a directory that holds Bun's
   crates and std's (cargo wants one `directory`; vendor/ is also where Bun puts the path dependencies lol-html and
   rust-argon2, which have no .cargo-checksum.json).
Not LTO (profile release-local sets lto off; Rust's ThinLTO in the link is turned off too: the link of the whole
program in one LTO step needs more memory than the build machine has to give). The binary is bigger and somewhat
slower than upstream's for that; turn them on (--lto=on --rust-lto=on) once a first build works.
The git revision (shown by `bun --revision`) is the tag's commit, given as GIT_SHA (no .git in a tarball). canary=off:
a release, not a canary.

## Options

cargopath: Cargo.toml's path dependencies vendor/lolhtml and vendor/rust-argon2 are fetched into place by Bun's own build
(scripts/build/deps), so the release tarball lacks them and `cargo vendor` cannot resolve Cargo.lock: the fetch unpacks the
two archives (below, the same ones the prefetch cache gets) there first. npmskip: the tarball's tests carry lockfiles of their
own (test/cli/install/migration/pnpm/.../pnpm-lock.yaml, which is not a lockfile dkbuild reads), and so does the WebKit snapshot
(LayoutTests, PerformanceTests: some name registries of the WebKit developers that we cannot reach); only the lock in files/ counts.

## History

Newest first.

- 2026-12-27: r1 second failure, in setup: it checked for compiler_builtins among std-vendor's crates, but it is a
  path crate of library/ now (library/compiler-builtins). The check is that every crates.io package of std's
  library/Cargo.lock is in the vendored directory.
- 2026-12-27: r1 first build failed before bun's own build: dkbuild's build prologue indexed the test fixtures'
  package-lock.json files that npmskip leaves out of the fetch ("not in the store"). Fixed in dkbuild (the build
  honours npmskip too); the recipe is unchanged.
- 2026-12-27: moved from wip/queue to packages/ for rscode (it runs VS Code's extension host on Bun). builddeps:
  libatomic-devel is libatomic-chimera-devel here (no recipe provided the first name). The notes moved out of
  package.toml.
- 2026-12-21: written; not built.
- 1.5.0 r1 (2027-01-01): the build stopped at Bun's own `npm ci` (ENOTCACHED, undici-types-8.3.0.tgz). dkbuild indexes
  the offline npm cache from the package-lock.json files under /build when a phase starts; files/package-lock.json is in
  /dkbuild/files, and Bun's tree has no package-lock.json until scripts/build/npm-ci.ts writes one during the build,
  so no package was indexed. Setup copies files/package-lock.json to the tree's root (as incus-ui and others do); the
  build's npm-ci.ts then writes the same translation over it. Not built.
  The next run failed the same way: the index is made once, before setup ("npm cache /tmp/npm-cache: 0 tarball(s)"),
  so a lockfile copied in setup is not read. Setup now also runs `node /dkbuild/npm-offline.js` on it, as adguardhome,
  emscripten and incus-ui do, and checks that the index is not empty. Not built.
  The next run got through npm (42 packages) and stopped linking the Rust proc macros (rustversion, paste): "unable to
  find library -lgcc_s". Setup links /usr/lib/libgcc_s.so to LLVM's libunwind in the build root, as the rust recipe
  does. Not built.
  The next run linked the proc macros and stopped at the second of the build's three `npm ci` runs, in
  src/node-fallbacks (ENOTCACHED, xtend-4.0.2.tgz): only the top directory's bun.lock had a package-lock.json here.
  files/ gains the other two translations (bunlock2npm.py; it reproduces files/package-lock.json exactly), which
  setup copies in and indexes. Not built.
  The next run got through all three npm installs (154 packages) and stopped unpacking the prefetched Node.js headers:
  "tar: ... Cannot change ownership to uid 1001, gid 1001: Invalid argument" (root in the build keeps the archive's
  owners). The environment sets TAR_OPTIONS=--no-same-owner, as 0ad and alertmanager do. Not built.
  The next run got to WebKit and stopped in WTF: "use of undeclared identifier 'malloc_trim'". Bun's build script
  chooses musl only when /etc/alpine-release exists (detectLinuxAbi), so it built for glibc ("target linux-x64-gnu":
  HAVE_MALLOC_TRIM on, and the musl branch of flags.ts that setup edits was not used). The build passes --abi=musl. Not
  built.
  With --abi=musl alone, the next run stopped at once: "--abi=musl requires a musl sysroot when cross-compiling" (the
  host still counted as glibc, so a musl build was a cross build). Setup makes detectLinuxAbi also answer musl when
  /lib has musl's dynamic loader (ld-musl-*); --abi=musl stays. Not built.
  The next run, with musl detected, compiled everything (WebKit included) and bun-profile failed to link: undefined
  v8::Array::New(..., std::function<...>) and v8::CpuProfiler::CollectSample(..., std::optional<unsigned long>). The
  Rust runtime spells these as libstdc++ mangled names on Linux; our C++ uses libc++. Setup swaps in the libc++ names
  (the ones its FreeBSD branch has). Not built.
  The next run linked bun and its build finished ("[build] done"); the recipe then looked for build/release-local/bun,
  but the release-local profile builds in build/release (config.ts names the directory by build type; only clean.ts's
  help text says release-local). The build and install steps use build/release. Bun's own binary checks warned (libc++
  and libunwind are shared, a static initializer) but do not fail a local build. Not built.
