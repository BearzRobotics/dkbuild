# pnpm

pnpm, the Node.js package manager. Recipes with pnpm-lock.yaml files install offline through npmdeps (dkbuild serves
the store to pnpm as a registry on 127.0.0.1).

- Since 12, pnpm is a Rust program (the old JavaScript one is gone from the npm package): the npm package `pnpm` is
  only a wrapper whose install script links a native binary from an `@pnpm/exe.<platform>` package, or downloads one.
  So it is built here from the release tag: `cargo build -p pnpm-cli --bin pnpm` (crates through cargodeps), as
  upstream's release workflow builds each platform's binary.
- Installed in upstream's release layout: /usr/lib/pnpm/pnpm with dist/ beside it (node-gyp and its packages, which
  the binary runs from `<exe dir>/dist/node-gyp-bin` to build native modules); dist/ is taken from the npm package,
  which carries the same payload. pnpm, pn, pnpx and pnx in /usr/bin are links to the one binary (the npm package's
  install.js does the same).
- rust-toolchain.toml names the Rust it is released with (1.101.0 for 12.31.0); the tree's `rust` must be at least
  that.
- Up to 11.25.0 the package was the npm package's bundled JavaScript in /usr/lib/node_modules/pnpm.

## History

Newest first.

- 2026-12-27: 12.31.0 r1 failed at install (no LICENSE at the top of the npm package) and, had it installed, would
  have run `bin/pnpm.mjs`, which looks for the native binary and downloads it. Rewritten as a source build. The notes
  moved out of package.toml. Not built.
- 2026-12-25: 11.25.0 -> 12.31.0 (upstream major release; the user: majors before the world).
