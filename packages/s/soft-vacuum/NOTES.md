# soft-vacuum

Soft Vacuum: a port of Airwindows' Hard Vacuum (tube-style distortion) with parameter smoothing and up to 16x
linear-phase oversampling. No editor. One of the plugins in Robbert van der Helm's nih-plug repository (Rust). Built
here: the VST3 plugin (`/usr/lib/vst3/Soft Vacuum.vst3`) and the CLAP plugin (`/usr/lib/clap/Soft Vacuum.clap`). No
standalone (the plugin exports only CLAP and VST3), so no default-audio question.

## Source

A git snapshot, not a release: opted in by the maintainer (2027-01-01, all snapshot-only plugins of
docs/audio-plugins.md). The plugin has never had a release tag (the repository's tags are spectral-compressor-* and
buffr-glitch-0.2.0, plus the moving `latest-builds`); upstream distributes it only as CI builds. Pinned: nih-plug master
at de421011f41a (2026-09-03, "Persist latest plugin builds in a release", the newest commit when written), one source
for all seven untagged nih-plug plugins (diopser, crisp, crossover, loudness-war-winner, puberty-simulator,
safety-limiter, soft-vacuum). Version `0_git20260903`: no release before it (the crate's own Cargo.toml version was
never tagged). The framework and all its plugins share one workspace and one Cargo.lock.

## Build

As spectral-compressor and buffr-glitch (the tagged nih-plug plugins): nih-plug's bundler, `cargo run -p xtask -- bundle
soft_vacuum --release`, with --frozen, --offline and -j passed on to the `cargo build` it runs; it writes the VST3
bundle and the CLAP file to target/bundled under bundler.toml's name ("Soft Vacuum").

## Decisions

- **patches/workspace-members.patch** (Cargo.toml): the workspace keeps nih_plug_derive, nih_plug_xtask, xtask and
  plugins/soft_vacuum (the root package is nih_plug itself). The full workspace pins four git revisions of baseview
  v0.1.0 (nih_plug's standalone, nih_plug_vizia, nih_plug_iced, nih_plug_egui and the byo_gui examples), and `cargo
  vendor` refuses that ("found duplicate version of package baseview v0.1.0 vendored from two sources"). Only the
  members this plugin needs remain.
- **files/Cargo.lock** (cargolock=.): the snapshot's lock, pruned to the trimmed workspace by `cargo metadata` (231
  packages, lockfile version 3 as upstream's). No version changed: only packages the trimmed workspace does not use were
  dropped. Unlike the tagged plugins' locks, no `time` or `libc` update is needed: master already locks time 0.3.37 and
  libc 0.2.170 (libc 0.2.146 and later alias the LFS64 names musl 1.2.4 dropped). nih_plug on master uses anymap3 1.0.1
  (not anymap 1.0.0-beta.2, which lamb fixes), so no anymap change either.
- **No dangerous_implicit_autorefs allowance**, unlike the tagged plugins: master's buffer iterators already borrow
  explicitly (`(&(*self.buffers))`); a host `cargo check -p nih_plug` without the allowance passes.
- **.cargo**: unlike the tagged plugins (whose .cargo/config had to go), master's file is .cargo/config.toml (the `cargo
  xtask` alias only); the fetch's .cargo/config.toml carries that alias beside the vendored sources, so setup only
  checks the vendored directory is configured.
- **Check**: the plugin's unit tests (src/oversampling.rs) and the framework's (`cargo test -p nih_plug -p soft_vacuum
  --lib`).
- **CPU**: no target-cpu or rustflags: x86-64 baseline.

## AppStream add-on (files/org.fenriros.plugins.SoftVacuum.metainfo.xml)

Extends `ardour9`, `carla`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`, `element`, `com.giadamusic.Giada`,
`org.audacityteam.Audacity`, `org.audacityteam.Audacity3` (an effect; not `lmms`: VST3/CLAP only).

## Checked without a build (2027-01-02)

`dkbuild check` and `dkbuild fetch` pass (the crates vendor with the patch and the lock). A host `cargo check --release
--frozen --offline -j2` (rustc 1.101, musl) on the fetched crates (the fetch's list laid in as vendor/, its
.cargo/config.toml) with the setup applied, of `-p soft_vacuum -p xtask --lib --tests` (the check's test code included):
passes. Not checked: the build itself (codegen and linking), the check's tests, the plugin loading in a host.

## Licences

- Soft Vacuum: GPL-3.0-or-later (plugins/soft_vacuum/COPYING). nih-plug itself: ISC (LICENSE, installed as
  nih-plug-LICENSE).
- VST3 bindings (vst3-sys): GPL-3.0-or-later, so the VST3 build is GPL-3.0.
- Hard Vacuum, which src/hard_vacuum.rs ports: Airwindows, MIT.
- Crates: mostly MIT OR Apache-2.0; Zlib, BSD-3-Clause. Taken from the lock, not audited one by one.

## History (newest first)

- 0_git20260903 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.