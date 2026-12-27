# zword-gui

zword's desktop client (egui): open a binary, browse functions, read pseudocode with the cited
instructions, references, strings, hex and graph views, and annotate. It runs the engine,
`zword-mcp` (package `zword`), over stdio, looking beside itself and then on PATH, or attaches to a
session of the same user. Upstream calls it a preview and releases it for Windows only; on Linux it is
built from source as gui/DEVELOPMENT.md describes.

## Build

- `gui/` is its own Cargo project ([workspace] of its own, its own Cargo.lock). `cargolock=gui`: the
  recipe's files/Cargo.lock is that file, unchanged (sha256
  d9bde24f78bab9f156152402845ec4f03895f85fc0fb31d4024e9538d2994bff, 0.2.6); replace it with the new
  gui/Cargo.lock at each update.
- No C libraries at build time: Wayland, X11, EGL/GL and xkbcommon are opened at run time (winit's
  `wayland-dlopen`, x11-dl, glutin), so the library scan cannot see them and they are listed in
  rundeps: wayland-libs, libxkbcommon-libs, libx11, libxcursor, libxrandr, libxi, libglvnd and mesa,
  as upstream lists them. File dialogs use the desktop portal (rfd, no GTK in the program):
  xdg-desktop-portal with its GTK back end (upstream's list), and fontconfig.
- Not enabled: the `qa` feature (scripted screenshots for upstream's tests, macOS crates).
- The fonts (Inter, JetBrains Mono, SIL OFL 1.1) are built into the program: their licences are
  installed, and the package licence is Apache-2.0 AND OFL-1.1.
- Upstream ships no .desktop file or Linux icon: the recipe writes zword-gui.desktop (StartupWMClass is
  the program's app id, `zword-gui`, src/paths.rs) and installs the 256x256 window icon.

## History

Newest first.

- 2026-12-27: new, 0.2.6 (the user: "lets get the gui for it as well"). The first fetch took zword's
  crate list (dkbuild adopted a plain list that zword had just fetched as if it were an old cache);
  dkbuild fixed (`<sha256>.own`). Not built.
