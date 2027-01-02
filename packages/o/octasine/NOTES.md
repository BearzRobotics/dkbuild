# octasine

OctaSine by Joakim Frostegård: a four-operator FM synthesizer in Rust (iced GUI on baseview, drawn with OpenGL). Built
here: the CLAP plugin (`/usr/lib/clap/octasine.clap`) and the VST2 plugin (`/usr/lib/vst/octasine.so`, through the vst
crate, no Steinberg SDK). No standalone program upstream.

## Source

Release v0.9.1 (2024-07-03, the latest tag; GitHub greatest-ape/OctaSine). Its Cargo.lock pins git dependencies
(iced_baseview, baseview, iced_audio and others at the revs upstream names, nih-plug's bundler for xtask); cargodeps
vendors them with the registry crates at fetch time.

## Build

Upstream's README: nih-plug's bundler through the workspace's xtask, once per format (`--features vst2`, then
`--features clap`). It runs `cargo build` with the arguments after the package, so --frozen, --offline and -j reach it,
and copies the library into target/bundled as octasine.so (VST2) and octasine.clap. bundler.toml is absent, so the names
are the package's.

## Decisions

- **.cargo/config removed** in setup: it holds only the `cargo xtask` alias, and cargo reads `.cargo/config` in place of
  the `.cargo/config.toml` dkbuild writes (the vendored sources) when both exist. The alias is spelled out in the build.
- **CPU**: no target-cpu or rustflags. The AVX code paths are chosen at run time (`is_x86_feature_detected!`), with SSE2
  and plain fallbacks: x86-64 baseline.
- **Check**: `octasine-cli bench-process` renders with each SIMD path the CPU has and compares each output's hash with
  upstream's reference values; a mismatch fails. Not run: nothing was built.
- **Formats**: CLAP and VST2 (upstream's two). No VST3 or LV2 upstream.
- **zenity** in rundeps: on Linux the patch/bank open and save dialogs are tinyfiledialogs, which runs zenity (or
  kdialog); without one the buttons do nothing. mesa: OpenGL.
- No standalone program, so no default-audio question.

## AppStream add-on (files/org.fenriros.plugins.OctaSine.metainfo.xml)

An instrument with CLAP and VST2: extends `ardour9`, `carla`, `lmms` (VST2), `org.rncbc.qtractor`, `org.zrythm.Zrythm`
(Gjallar) and `element`. Not Giada (LV2/VST3 only) nor Audacity (effects only).

## Checked without a build (2027-01-02)

`dkbuild check` and `dkbuild fetch` pass; the git dependencies vendor cleanly. A host `cargo check` (rustc 1.101, musl,
-j2, against the repository's -devel files) of octasine with both features, octasine-cli and xtask on the vendored tree
passes. Not checked: the build itself (codegen, linking), the plugins loading, the check's hashes, the VST2 plugin's
name (the test expects it to start with "OctaSine v0." as upstream's VST2 wrapper names it).

## Licences

- OctaSine: AGPL-3.0-only (LICENSE).
- Open Sans (compiled in): Apache-2.0 (contrib/open-sans/LICENSE.txt, installed as OpenSans-LICENSE.txt).
- Crates: mostly MIT OR Apache-2.0; ISC (nih-plug's xtask, build-time only), Zlib, MPL-2.0, BSD-3-Clause. Taken from the
  lock's crates, not audited one by one.

## History (newest first)

- 0.9.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
