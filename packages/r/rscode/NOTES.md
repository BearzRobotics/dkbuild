# rscode

RSCode (github.com/rokartur/rscode, Apache-2.0) is VS Code's workbench rebuilt in Rust on GPUI (Zed's GPU UI toolkit),
with no Electron and no Chromium. VS Code extensions run unchanged in an extension host on Bun (or Node), built from
the VS Code source tree. Asked for by the user on 2026-12-27 as the answer to the Electron problems of code-oss;
electron and code-oss stay in the tree beside it.

## Why, against code-oss and Electron

- **Packaging Electron.** code-oss needs an `electron` package: Chromium built from source and kept working on musl,
  for each Electron major VS Code moves to (VS Code 1.151 is on Electron 43). code-oss is at 1.138.0. rscode needs no
  Chromium: the UI is Rust/GPUI on Vulkan, and webviews go through the system WebKitGTK (webkit2gtk 4.1), which the
  tree builds anyway.
- **Run time.** Electron starts a Chromium browser per window, and the workbench is JavaScript in its renderer. rscode
  draws natively with GPUI; only extensions run in JavaScript (in Bun).
- **Following VS Code.** A rscode release tracks one VS Code release (1.151.0.6 = VS Code 1.151.0, port build 6); its
  build reads the VS Code tree for the extension host and built-in extensions, so both are a source here.
- **Young.** Upstream's repository was created on 2026-11-25. Where it falls short of VS Code, code-oss is still there
  (the user: electron and code-oss stay).

## How the build goes

Upstream's own steps (README "Build"), each made offline:

1. **VS Code 1.151.0** (second source): `pnpm install` and `pnpm run compile`. npmdeps reads its three pnpm-lock.yaml
   (root, build/, remote/; the postinstall installs build/ and remote/ itself, frozen through `pnpm_config_*`).
   - `nativeBuild` in package.json is set to the system Node (runtime node, its version) in place of Electron 43:
     here the native modules are loaded by Bun or Node in the extension host, never by Electron. They build from
     source against /usr/include/node (nodejs-devel).
   - build/agent-sdk/*/package-lock.json (Claude and Codex agent SDKs) is not read (npmskip): the postinstall does not
     install it and RSCode ships no AI.
   - The postinstall's download of Electron's `electron.d.ts` is a source; with the checksum
     build/checksums/electron.txt names in place, it downloads nothing (checked in setup).
   - VS Code pins pnpm 12.26.0 (`packageManager`); the tree's pnpm 12 is accepted (same major, not older). pnpm is
     told not to switch to the pinned version (which would download it).
2. **The extension host bundle**: `bun port/tools/build/build-exthost` (Bun.build of VS Code's src/ with port/patches).
3. **The app**: `cargo build --release -p app` in native/. Upstream runs it through cargo-gc (`cargo gc build`), which
   only keeps target/ small between builds: not needed for one clean build, so not packaged.
   - Crates: cargodeps with `cargolock=native` (the Cargo project is in native/; the first Cargo.lock below the top
     would be extensions/builtin/blood's). files/Cargo.lock is upstream's native/Cargo.lock unchanged: on an update,
     copy the new one (`gh api repos/rokartur/rscode/contents/native/Cargo.lock?ref=<tag> -H 'Accept:
     application/vnd.github.raw'`). It has 21 git dependencies (gpui-fast, libghostty-rs, zed's forks), which cargo
     vendor takes like registry crates. native/vendor/ (gpui-fast, notify, onig, khronos-egl, path patches) is
     upstream's own and stays.
   - native/rust-toolchain.toml pins Rust 1.100.0 (gpui-fast uses `trim_prefix`): the tree's rust must be >= 1.100.
   - libghostty-vt-sys builds Ghostty's libghostty-vt with Zig (0.17) from GHOSTTY_SOURCE_DIR (third source, the
     commit libghostty-rs pins) and its five Zig packages from GHOSTTY_ZIG_SYSTEM_DIR (`zig build --system`), the list
     in port/tools/build/fetch-ghostty-zig-packages. Its build.rs patches its own clone (VS16 after an emoji modifier
     base) but not a GHOSTTY_SOURCE_DIR, so setup makes the same change.
4. **The app folder**: `bun port/tools/linux/package-linux` with OUT=/usr/lib/rscode in $pkgdir, stopped after the app
   folder (the rest makes AppImage, tar, deb, rpm and pacman archives and the update feed).
   - The built-in extensions from Open VSX (product.json builtInExtensions and port/product.json
     portBuiltInExtensions) are sources, unpacked where port/tools/build/fetch-builtin-extensions keeps them; it then
     downloads nothing. tombi's linux-x64 VSIX carries a prebuilt `tombi` language server (static-pie, runs on musl);
     Open VSX has no musl build of it, and no tombi package exists yet.
   - tsrs: the packager downloads @tsrs/linux-x64-gnu (glibc) from npm; a sed makes it link the `tsrs` package
     (built from source) instead.
   - It copies the bun it runs on beside rscode; install removes it: rscode runs the `bun` on PATH (the bun package,
     >= 1.4.5, which it checks) when none is beside it.
   - `git rev-parse HEAD` for product.json's commit fails without .git: the tag's commit (RSCODE_COMMIT); the date is
     the tag's (PRODUCT), not the build's.
   - product.json's updateUrl and downloadUrl are removed: without updateUrl the updater is off
     (native/crates/app/src/update.rs, MissingConfiguration). Updates come from the package.

## Run time

- `rscode` (/usr/bin, upstream's code.sh), the desktop file com.rokartur.rscode.desktop.
- Bun needs x86-64-v2 (the i7-920 has it); `rscode --node` runs the extension host on Node instead.
- The flake in upstream's repository (which repackages the release binary) names what the binary loads: GTK 3,
  WebKitGTK 4.1, cairo, glib, sqlite, openssl, libxkbcommon, Vulkan, Wayland.

## History

Newest first.

- 2026-12-27: 1.151.0.6, written; not built. Needs rust >= 1.100 (1.101.0 queued), bun 1.5.0 (queued), pnpm 12
  (recipe 12.31.0) and the tsrs package.
