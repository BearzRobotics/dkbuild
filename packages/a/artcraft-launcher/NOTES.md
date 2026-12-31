# artcraft-launcher

artcraft-launcher: part of the Craft App Suite (storytold), pure Rust on egui/wgpu. Install, update and launch
the Craft App Suite Crates vendored on the host (cargodeps), git dependencies included (storytold/craft-libs,
the storytold forks of egui and winit, winprint.rs which is Windows only but in Cargo.lock). Optional build
input included: craft-fonts at the commit upstream's CI uses (CRAFT_FONTS_DIR, embedded in the binary) -- not
used by this app. Both unpack as further sources in /build. Windowing (Wayland, X11, xkbcommon) and the GPU
(Vulkan, EGL) are opened at run time, so they are run-time dependencies, as for alacritty. Generated from the
wordcraft recipe's pattern; source edits: none. Not built yet when written. drop-unused-patches.patch
(Cargo.toml and Cargo.lock): the egui fork [patch] entries no member uses (egui_demo_lib, egui_inspection,
...) are removed, as cargo vendor leaves those crates out and the offline build then failed in cargo ("patch
location ... does not contain packages matching egui_demo_lib").

- 2026-12-25: 0.19.2 -> 0.21.3 (upstream minor release; the pre-rebuild update batch). Not built.
- 2026-12-31: since 0.21, crates/core/build.rs downloads the launcher's app catalog from getartcraft.com
  (launcher-catalog.toml and its Ed25519 signature, checked against the key in assets/) and the icon of each app
  it lists (launcher-app-icons/, launcher-nightly-icons/; each URL carries the icon's sha256), and embeds them;
  the world's offline build stopped there ("Failed to fetch signed catalog ... and no verified local cache
  exists"). They are sources now (45: the catalog, its signature, 23 app icons, 20 nightly icons; every icon
  matched the digest the catalog gives), laid out in ARTCRAFT_CATALOG_DIR, which build.rs reads first; it still
  checks the signature and every icon's digest. The catalog's URL has no version: when getartcraft.com publishes
  a new one, `dkbuild fetch` of an empty cache fails on its sha256, and the catalog and icon sources are
  regenerated from the new catalog (a build from the cache is unaffected). Not built.
