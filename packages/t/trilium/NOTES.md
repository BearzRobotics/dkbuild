# trilium

Trilium Notes (TriliumNext, github.com/TriliumNext/Trilium; the original zadam/trilium is archived): a
hierarchical note-taking application. One pnpm monorepo builds both programs packaged here:

- `trilium`: the desktop application (apps/desktop), run on the system Electron as /usr/lib/trilium (the app
  directory upstream's `desktop:build` writes to apps/desktop/dist: main.cjs, preload.cjs, assets, the client in
  public/, pdfjs-viewer, share-theme and the few node_modules it loads at run time). electron-forge is not used:
  it would download an Electron and pack an asar; the fuses it sets belong to a packaged Electron binary.
- `trilium-server`: the server (apps/server, `server:build`), the web interface and sync target, on the system
  Node.js as /usr/lib/trilium-server/main.cjs. Inert: a dinit service in /usr/lib/dinit.d that is not enabled,
  bound to 127.0.0.1, a `trilium` system user, no password (the first visitor sets it: README.FenrirOS says to
  finish the setup before exposing it). The same build steps as upstream's flake.nix `server` output.

## Version: 0.104.1, not the newest release

The newest stable release is 0.109.0 (2026-12-25); 0.104.1 (2026-07-25) is the newest one built for Electron 42,
which is the tree's (42.11.18). Electron by release: 0.104.1 42.7.1, 0.105.0 43.4.0, 0.106.x 44.4.3,
0.107.0 45.2.3, 0.108.x and 0.109.0 45.x. The JavaScript does not only run on a newer Electron, it uses its API:
0.109.0's apps/desktop/src/services/window.ts calls `electron.clipboard.read()`/`write([new
electron.ClipboardItem(...)])`, the clipboard API of Electron 44 (breaking-changes.md, "clipboard module
rearchitected"), which 42 does not have. Like code-oss (1.138.0, the last Code - OSS on Electron 42), the recipe
takes the release made for the tree's Electron. Move to the newest release when the tree has Electron 45
(docs/unbuildable.md lists signal-desktop for the same reason). Expect from 0.105+: better-sqlite3 13 (it ships
prebuilds/ and upstream's build trims them, refusing to go on without one for linux-x64: that step needs a
change), sherpa-onnx-node (meeting transcription, a glibc-only prebuilt addon with onnxruntime: needs
onnxruntime, wip/queue, and sherpa-onnx built here), and upstream's own override of @electron/node-gyp to the
registry's node-gyp (the codeload workaround below goes away).

The server could follow the newest release on its own (it needs no Electron), but that would be a second
recipe on a different source; not done.

## Offline build

- npm packages: `npmdeps` from pnpm-lock.yaml (lockfile v9), served to pnpm on 127.0.0.1 by the store's
  registry; `pnpm install --frozen-lockfile --ignore-scripts --config.trustLockfile=true` as in element-desktop.
  The packageManager fields (root, apps/build-docs, apps/web-clipper) are removed so pnpm does not fetch pnpm
  11.15.1.
- One lockfile package is a GitHub tarball, not a registry package: @electron/node-gyp
  (codeload.github.com/electron/node-gyp/tar.gz/06b29aaf..., a dependency of @electron/rebuild, which this
  build never runs). The fetch stores it by its integrity like the rest (checked: it matches the lockfile's
  sha512), but pnpm-registry.js serves only registry paths, so setup starts a second pnpm-registry.js on port
  4874 for that one tarball and points the lockfile's `tarball:` at it (sed, checked with grep). pnpm still
  checks the integrity.
- Native module: better-sqlite3 12.11.1 (V8 API, not Node-API) is compiled from the npm package's sources,
  which carry the SQLite amalgamation (deps/sqlite3) with better-sqlite3's own compile options; once with the
  system Node.js headers (nodejs-devel, `--nodedir=/usr`) for the server, once with Electron's headers
  (electron-devel, `--nodedir=/usr/include/electron/node_headers`) for the desktop, in
  apps/desktop/node_modules, which upstream's build copies in preference to the hoisted one. The 12.x npm
  tarball has no prebuilt binaries (prebuild-install would download one; install scripts are off). It is not
  linked to the system SQLite: better-sqlite3 builds only its bundled amalgamation or another amalgamation
  given as `sqlite3=` (no shared library), as upstream releases it.
- Not built here, from npm as tarballs: esbuild's Go binary, rolldown's and lightningcss's musl addons (vite 8;
  the libgcc_s shim in `environment`, as in lemmy-ui), the WebAssembly of tesseract.js-core and pdf.js. These
  are build tools or WebAssembly, as in the other npm recipes.
- The upstream postinstall (scripts/electron-rebuild.mts: @electron/rebuild, which downloads Electron's
  headers, then `pnpm prepare`) is not run: the desktop and server builds run the pdfjs-viewer and share-theme
  builds themselves, and web-clipper's `wxt prepare` is only for that browser extension.

## Run time

- Desktop: `trilium` runs `/usr/bin/electron /usr/lib/trilium`; notes in ~/.local/share/trilium-data
  (TRILIUM_DATA_DIR). The resource directory is the app directory (getResourceDir: `__dirname` under
  Electron), so no TRILIUM_RESOURCE_DIR is set.
- Server: `trilium-server` runs main.cjs with the system node; its resource directory is the directory of
  main.cjs. Its better-sqlite3 is compiled for the system Node.js ABI: a Node.js major update needs a rebuild of
  this package.
- Network on its own: the client's update check against api.github.com ("Check for updates", on by default;
  left as upstream has it, said in README.FenrirOS). OCR (off by default) has tesseract.js download language
  data from its CDN; the tree's tesseract-data has the .traineddata files, but tesseract.js reads gzipped ones
  by default and pointing it there is a source change: not done.

## Unsure (not built)

- Whether pnpm 12 accepts the rewritten tarball URL of the git-hosted entry under --frozen-lockfile (it
  should not re-resolve dependencies of dependencies, but this is not tried), and whether it treats a
  `gitHosted: true` resolution from 127.0.0.1 like any tarball (the package has no prepare script).
- better-sqlite3 12.11.1 against Electron 42's headers with clang and libc++ (upstream builds it against
  Electron 42.7.1 with electron-rebuild).
- The vite 8 client build under musl (rolldown's musl addon with the libgcc_s shim).
- `!check`: the test suites (vitest, playwright) need browsers and a display.

## History (newest first)

- 2026-12-28: new recipe, 0.104.1 (the newest release for Electron 42; 0.109.0 needs Electron 44+, above),
  with the server as trilium-server. Asked for by the user ("Can we get a trilium note package"). Not built.
