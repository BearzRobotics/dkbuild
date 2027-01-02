# spectral-compressor

Spectral Compressor by Robbert van der Helm: a compressor with up to thousands of bands, one per FFT bin, whose
thresholds can follow a sidechain's spectrum (spectral matching), plus upwards compression. One of the plugins in the
nih-plug repository (Rust), with VIZIA editor (nih_plug_vizia, drawn with OpenGL through femtovg). Built here: the VST3
plugin (`/usr/lib/vst3/Spectral Compressor.vst3`) and the CLAP plugin (`/usr/lib/clap/Spectral Compressor.clap`). No
standalone.

## Source

The nih-plug repository at the tag `spectral-compressor-0.4.3` (2023-03-31, plugins/spectral_compressor/CHANGELOG.md).
The framework and all its plugins share one workspace and one Cargo.lock. Only two nih-plug plugins have release tags:
this one and buffr-glitch 0.2.0. The others (Diopser, Crisp, Crossover, Loudness War Winner, Puberty Simulator, Safety
Limiter, Soft Vacuum) have none: they are packaged as
snapshots of one master commit (opted in), diopser, crisp, crossover and the rest.

## Build

The plugin's README: nih-plug's bundler, `cargo run -p xtask -- bundle spectral_compressor --release`, with --frozen,
--offline and -j passed on to the `cargo build` it runs; it writes the VST3 bundle and the CLAP file to target/bundled
under bundler.toml's name.

## Decisions

- **patches/workspace-members.patch** (Cargo.toml): the workspace keeps nih_plug_derive, nih_plug_vizia, nih_plug_xtask,
  xtask and plugins/spectral_compressor (the root package is nih_plug itself). The full workspace pins three git
  revisions of baseview v0.1.0 (through nih_plug_egui, nih_plug_iced and nih_plug_vizia), and `cargo vendor` refuses
  that ("found duplicate version of package baseview v0.1.0 vendored from two sources"): the fetch could not vendor
  anything. Only the members this plugin needs remain.
- **files/Cargo.lock** (cargolock=.): the tag's lock, pruned to the trimmed workspace (346 packages; `cargo metadata
  --locked` accepts it), with one update: `time` 0.3.20 fails with rustc 1.80 and later (E0282 in its format_description
  parser), so it moved to 0.3.37 (`cargo update -p time --precise 0.3.37`), which brings time-core 0.1.2, time-macros
  0.2.19, deranged 0.3.11, num-conv 0.1.0 and powerfmt 0.2.1; serde/serde_derive 1.0.184, proc-macro2 1.0.113, quote
  1.0.47 and syn 2.0.119 as cargo chose for those. Second update: libc 0.2.139 to 0.2.147 (`cargo update -p libc
  --precise 0.2.147`): getrandom 0.2.8 calls `libc::open64`, which 0.2.139 links as the symbol open64 that musl 1.2.4
  removed (the build script of unicode-linebreak failed to link in a host `cargo check`); libc 0.2.146 and later alias
  the LFS64 names to the plain ones on musl. Nothing else changed.
- **dangerous_implicit_autorefs allowed** (sed in setup, two files): nih_plug's buffer iterators (src/buffer/blocks.rs,
  samples.rs) call slice methods on `(*raw_pointer)`, which rustc 1.89 and later reject with this deny-by-default lint
  (14 errors in a host `cargo check`). Where nih-plug is a dependency, cargo caps its lints and the same code builds
  (the OneTrick plugins); here the framework is the workspace root. The autoref is what the code means (the pointer is
  valid while the iterator lives), so `#![allow(dangerous_implicit_autorefs)]` heads those two modules.
- **.cargo/config removed** in setup: only the `cargo xtask` alias; cargo reads it in place of the `.cargo/config.toml`
  dkbuild writes (the vendored sources).
- **Check**: the plugin has no tests; the framework's unit tests (`cargo test -p nih_plug --lib`).
- **CPU**: no target-cpu or rustflags: x86-64 baseline.
- No standalone program, so no default-audio question.

## AppStream add-on (files/org.fenriros.plugins.SpectralCompressor.metainfo.xml)

Extends `ardour9`, `carla`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`, `element`, `com.giadamusic.Giada`,
`org.audacityteam.Audacity`, `org.audacityteam.Audacity3` (an effect; not `lmms`: VST3/CLAP only).

## Checked without a build (2027-01-02)

`dkbuild check` and `dkbuild fetch` pass (the crates vendor with the patch and the lock). A host `cargo check` (rustc
1.101, musl, against the repository's -devel files) of the plugin and xtask on the vendored tree, with the setup
applied: passes (it failed before the libc update and the lint allowance; run with the vendored tree of the previous
lock plus libc 0.2.147 from the crate store). Not checked: the build itself (codegen and linking of the plugin), the
check's tests, the plugin loading.

## Licences

- Spectral Compressor: GPL-3.0-or-later (plugins/spectral_compressor/COPYING). nih-plug itself: ISC (LICENSE, installed
  as nih-plug-LICENSE).
- VST3 bindings (vst3-sys): GPL-3.0-or-later, so the VST3 build is GPL-3.0.
- Noto Sans (the editor's font, from nih_plug_assets): OFL-1.1, installed as NotoSans-LICENSE.
- Crates: mostly MIT OR Apache-2.0; Zlib, BSD-3-Clause. Taken from the lock, not audited one by one.

## History (newest first)

- 0.4.3 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
