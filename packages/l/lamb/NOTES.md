# lamb

Lamb (Bart Brouns, magnetophon): a lookahead compressor/limiter "soft as a lamb". The DSP is written in Faust (its
Rust output is in the tarball), the plugin in Rust on nih-plug with a vizia editor (gain reduction graph by cyma).
Brickwall limiter, compressor, leveler or clipper; attack and release with adjustable shape, release hold, adaptive
release, sidechain filter, 48/96/192 kHz variants chosen by the sample rate.

Installed: the VST3 bundle (`/usr/lib/vst3/lamb.vst3`), the CLAP plugin (`/usr/lib/clap/lamb.clap`) and nih-plug's
standalone program `/usr/bin/lamb` (JACK, or ALSA through cpal). No LV2 (nih-plug has none).

## Source

Tag v2.1.0 (2024-09-18, the latest release; GitHub magnetophon/lamb-rs); its release assets are binaries. The crates,
nih-plug and its forks of vizia, baseview, clap-sys, vst3-sys included, are git dependencies pinned by commit in
Cargo.lock; `cargodeps` vendors them. The `dsp` submodule (the .dsp sources) is empty in the archive and only used
with the `faust-rebuild` feature; the Rust code generated from it is in src/dsp_*.rs, so faust is not needed.

## Decisions

- **cyma-source.patch** (Cargo.toml, Cargo.lock): the git dependency `cyma` pointed at github.com/223230/cyma, which
  no longer exists (cargo: "revision not found"; GitHub: repository not found, 2027-01-02). The same commit,
  c6f305a ("Merge pull request #56 from 223230/feature-rms"), is in magnetophon/cyma, the lamb author's copy: only
  the URL changes.
- **baseview-unify.patch** (Cargo.toml, Cargo.lock) and the `cargopath=vendor/baseview` source: nih_plug pins
  baseview 579130e (2024-05-22), nih_plug_vizia and vizia_baseview pin 2c1b1a7 (2023-12-18). `cargo vendor` refuses
  two git revisions of one crate version ("found duplicate version of package baseview v0.1.0 vendored from two
  sources"), so the fetch could not vendor lamb at all. Every baseview from that git URL is `[patch]`ed to
  `vendor/baseview`, which holds 579130e. Between the two revisions baseview only gained API (Window::has_focus,
  Window::focus; src/window.rs and src/event.rs otherwise unchanged) and moved its X11 code from the xcb crate to
  x11rb. The lock change was made by `cargo metadata` (only the two git baseview entries and xcb/xcb-util, which
  only the old one used, go) and written back in lockfile version 3, as upstream's. `vendor/baseview` carries its own
  `[workspace]`: it is excluded from lamb's. `cargo metadata --offline --frozen` and `cargo tree` with the vendored
  crates resolve one baseview for nih_plug, nih_plug_vizia and vizia_baseview.
- **files/nih-plug-jack-physical-ports.patch** (vendored nih_plug, applied in setup): the standalone's JACK backend
  connected its outputs to `system:playback_N`, jackd's names, which PipeWire's JACK does not have, so it made no
  sound. It now takes the physical playback ports JACK lists (`client.ports(None, "audio", IS_PHYSICAL | IS_INPUT)`,
  jack_get_ports), PipeWire's default output first; under jackd these are system:playback_1, _2 as before. Inputs
  are not connected automatically, as upstream (nih-plug says so, to avoid feedback; `--connect-jack-inputs` does it),
  which matches the tree's rule for effects (outputs only, not the microphone: cf. x42-plugins). MIDI is not connected.
  vendor/nih_plug is a link into the read-only crate store, so setup replaces it with a copy before patching and
  empties its checksum list (as the ion recipe does for a vendored crate).
- **anymap** (vendored, sed in setup): anymap 1.0.0-beta.2, which nih_plug uses, re-adds Send/Sync to a
  `*mut dyn CloneAny` with an `as` cast, which current Rust refuses (E0804, seen with rustc 1.101: "cannot add auto
  trait `Send` to dyn bound via pointer cast"). The cloned value has the same concrete type as the original, which is
  Send/Sync, so the marker is sound. The compiler's suggested `core::mem::transmute` (same vtable) replaces the cast.
  anymap has had no release since 2022; later nih-plug moved to anymap3. Like nih_plug, the crate is copied out of the
  store and its checksum list is emptied.
- The standalone's backend choice is nih-plug's: `--backend auto` tries JACK first (PipeWire's libjack, opened with
  dlopen by jack-sys, hence rundeps `pipewire-libs`), then ALSA (cpal's default device: PipeWire's ALSA plugin).
- Bundles made by hand: upstream's `cargo xtask bundle` only copies the built library into `lamb.vst3/Contents/
  x86_64-linux/lamb.so` and `lamb.clap`; the recipe builds the library and the program with `cargo build` and copies.
- No desktop file: upstream ships none for the standalone (it is nih-plug's generic host window).
- CPU flags: none set; Rust's x86-64 baseline.

## AppStream add-on (files/org.fenriros.plugins.Lamb.metainfo.xml)

Extends the hosts that load VST3/CLAP effects: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` (VST3) and
`org.audacityteam.Audacity3` (VST3).

## Tests

No suite upstream (`!check`). test.toml loads the VST3 and CLAP plugins with Carla's scanner.

## Licences

- lamb: AGPL-3.0 (LICENSE; Cargo.toml says "AGPL-3.0", taken as -only).
- nih-plug: ISC; its VST3 wrapper links vst3-sys, GPL-3.0-or-later (upstream: "the VST3 feature requires GPL
  compatibility"). cyma: MPL-2.0. vizia: MIT. baseview and most crates: MIT OR Apache-2.0 (or MIT, Apache-2.0, BSD,
  Zlib, Unicode).
- Installed: LICENSE.

## History (newest first)

- 2.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
