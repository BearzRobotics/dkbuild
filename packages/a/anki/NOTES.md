# anki (work in progress)

Anki 26.11 (2026-12-09, the latest release; 26.12b1 is a beta): spaced-repetition flashcards. Rust core
(rslib, with the rsbridge Python extension), Svelte/TypeScript web components built with yarn 4 and vite,
and the PyQt6 desktop program (aqt). AGPL-3.0-or-later. Requested in the package request
(github.com/BearzRobotics/dkbuild/issues/1).

## How the recipe builds offline

Upstream supports distribution builds without downloads (docs/linux.md, "Packaging considerations"):
OFFLINE_BUILD=1 with NODE_BINARY, YARN_BINARY and PROTOC_BINARY, the translation submodules in place, and a
prepared Python environment in out/pyenv. The recipe meets those conditions with the tree's stores:

- Rust crates: `cargodeps` (Cargo.lock, 596 packages, two of them git crates of ankitects' forks, rust-url and
  linkcheck, at pinned commits: `cargo vendor` takes those). rust-toolchain.toml (Rust 1.99.0) is removed: the
  tree's Rust is newer, which upstream allows.
- JavaScript: `npmdeps` + `yarnberry`, files/yarn.package-lock.json made with `dkbuild yarn-lock yarn.lock`
  (839 packages; the yarn `patch:` entries are yarn's built-in compat patches, applied by yarn itself). yarn 4.11.0
  (package.json's packageManager) is a source. Anki's runner calls `yarn install --offline --ignore-scripts`,
  flags yarn 4 does not have: files/yarn turns it into `yarn install --immutable` against the store.
- Python: the system Python and the tree's packages (PyQt6 for the .ui compile, protobuf, hatchling, build);
  mypy-protobuf (protoc-gen-mypy) and types-protobuf, which the tree lacks and which are only needed while
  building, come from `pydeps` (files/python.lock, the versions of upstream's uv.lock) into a
  --system-site-packages venv at out/pyenv, the layout docs/linux.md asks for.
- uv is not in the tree: the only uv command an OFFLINE_BUILD runs is `uv build --wheel --out-dir --project`
  (BuildWheel); files/uv runs the same PEP 517 build with python-build (same hatchling backend and hooks).
- Translations: the tag's submodules ftl/core-repo and ftl/qt-repo, as archives of the commits 26.11 pins.
- out/buildhash: written before the build (the runner would call `git rev-parse`): the tag commit's 3bd44804.
- The wheels are tagged manylinux_2_35 by the build (ANKI_WHEEL_TAG); pip refuses those on musl, so they are
  installed under a plain linux_ tag. rsbridge links the bundled SQLite (rusqlite's `bundled`, upstream's
  choice) and OpenSSL (reqwest native-tls).
- Run time: mpv and lame for audio playback and recording (docs: "install mpv and lame").

## What remains (nothing of this was run)

1. `dkbuild fetch` refuses recipes outside packages/ ("not in the tree"), so the crates, the npm store and the
   pydeps wheels have NOT been fetched: the recipe has to move to packages/a/anki for its first fetch (as
   electron did). `dkbuild check wip/anki/package.toml` passes.
2. Not built. Likely trouble spots, in order: yarn 4 against dkbuild's local registry with .yarnrc.yml's
   npmMinimalAgeGate (set to 0 through YARN_NPM_MINIMAL_AGE_GATE; not tested); the Rust build on musl with
   RELEASE=2 (release-lto); the ninja graph expecting out/pyenv/bin/{mypy,ruff,pytest,...} (declared outputs of
   the pyenv step, only needed by the check targets, which `./ninja wheels` does not build); whether hatch_build.py
   finds everything under out/ when the wheel is built by python-build instead of uv.
3. docs/linux.md says "If you are using a distro that uses musl, Anki will not work": that is about upstream's
   binaries and PyPI's manylinux PyQt wheels; this build uses the system PyQt6 and a musl rsbridge, but nobody
   has run Anki on musl here yet.
4. Upstream's installer (qt/installer, a Briefcase app bundling its own Python) is not built: the package
   installs Anki itself and its `anki` entry point.

## History (newest first)

- 26.11 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written in wip/ as far as
  it goes without fetching or building; see "What remains".
- (2027-01-02, the maintainer: move anki to packages/): moved from wip/ so its crates, npm packages and Python deps can be fetched and the world can try it. Not built.
