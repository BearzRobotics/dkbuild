# onetrick-simian2

OneTrick SIMIAN2 by Punk Labs: a drum synthesizer after the hexagonal electronic drum kits of the 1980s. Rust, nih-plug,
an egui editor and Faust DSP. Built here: the VST3 plugin (`/usr/lib/vst3/OneTrick SIMIAN2.vst3`), the CLAP plugin
(`/usr/lib/clap/OneTrick SIMIAN2.clap`) and the standalone program `onetrick-simian2`. A cymbal-swell sample by Kevin
Hall (freesound 428614, CC0-1.0) is compiled in. It replaces OneTrick SIMIAN 1 (D and Dplug, not packaged).

## Source

Release 2.0.2 (2024-07-05, CHANGELOG.txt): the source archive Punk Labs publishes on the plugin's page. There is no
public repository and no tags: the archive is the release. It has no top directory, so $srcdir is /build. It carries its
Cargo.lock; nih-plug is a git dependency at cd9b589 (its master of the time, as every nih-plug user pins it), with
egui-baseview, rust-faust, vst3-sys, assert-no-alloc and clap-sys from git as well. cargodeps vendors all of them at
fetch time.

## Build

As README.txt: nih-plug's bundler, `cargo run -p xtask -- bundle onetrick_simian2 --release`, with --frozen, --offline
and -j passed on to the `cargo build` it runs. It writes the VST3 bundle, the CLAP file and the standalone binary
(src/main.rs, nih_export_standalone) under target/bundled with bundler.toml's name. The DSP is upstream's Faust output
committed in src/dsp/generated (Faust 2.74.6); README.txt gives the `faust` commands that remake it. It is used as
shipped: regenerating with FenrirOS's Faust 2.95 would change the code for no gain and add a build dependency.

## Decisions

- **Default audio (standalone)**: nih-plug's standalone picks JACK if a server answers (PipeWire's libjack:
  pipewire-libs), else ALSA's default device through cpal. Its JACK backend connects the outputs to
  `system:playback_1..n`, jackd's names, which PipeWire's JACK does not have: the program would start silent.
  files/nih-plug-jack-physical-ports.patch (the lamb recipe's, unchanged) makes it connect them to the physical playback
  ports JACK lists (PipeWire: the default output first). The vendored nih_plug is copied out of the crate store,
  patched, and its checksum list emptied; greps prove the change.
- **anymap** (vendored, sed in setup, as lamb): anymap 1.0.0-beta.2, which nih_plug uses, re-adds Send/Sync to a `*mut
  dyn CloneAny` with an `as` cast, which current Rust refuses (E0804, rustc 1.101, seen in a host `cargo check` of
  B-BOI). The clone has the same concrete type as the original, so the marker is sound; the compiler's suggested
  `core::mem::transmute` (same vtable) replaces the cast.
- **Formats**: VST3, CLAP and the standalone; auwrapper/ is macOS's Audio Unit (not built). No VST2 in nih-plug.
- **CPU**: no -C target-cpu or rustflags anywhere: x86-64 baseline.
- **One recipe per plugin**: each is its own release with its own archive, version and Cargo.lock (as the Socalabs
  plugins).
- **No check**: upstream has no tests. dktest loads both plugins with carla-discovery and runs `--help`.

## AppStream add-on (files/org.fenriros.plugins.OneTrickSIMIAN2.metainfo.xml)

An instrument with VST3 and CLAP: extends `ardour9`, `carla`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`, `element`,
`com.giadamusic.Giada`. Not `lmms` (VST2/LV2 only) and not Audacity (effects only). No desktop file or icon upstream for
the standalone.

## Checked without a build (2027-01-02)

- `dkbuild check` passes. `dkbuild fetch` does **not**: cargodeps unpacks the source with `tar -xf` (src/fetch.zig,
  dep_unpack), which cannot read a .zip (the build itself unpacks zips with unzip). Until dkbuild's dependency fetch
  reads zips, the crates cannot be vendored.
- `cargo vendor --locked` of the archive's lock on the host works (nih_plug, jack 0.11.4 and jack-0.7.3, alsa, cpal,
  midir vendored). On that tree (B-BOI) the setup script applies, and a host `cargo check` of onetrick_bboi and xtask
  (rustc 1.101, with the standalone feature, against the repository's -devel files) passes with both changes; without
  the anymap one it fails (E0804). nih-plug ffe9b61 and cd9b589 (SIMIAN2) have the same connect_ports, and all six locks
  have anymap 1.0.0-beta.2.
- Not checked: the build, the plugins loading, the standalone's sound.

## Licences

- OneTrick: GPL-3.0-or-later (LICENSE.txt).
- Fonts compiled in: Rajdhani and Teko (OFL-1.1), Font Awesome 6 Free (fonts OFL-1.1, icons CC-BY-4.0), Punk Labs'
  OneTrickIcons and PluginIcons (OFL-1.1), egui's fonts (OFL-1.1, Ubuntu-font-1.0, MIT OR Apache-2.0).
- Crates (NOTICES.txt, upstream's list of every dependency's notice): mostly MIT OR Apache-2.0; ISC (nih-plug), Zlib,
  BSL-1.0, MPL-2.0, BSD-1-Clause, Unicode-DFS-2016; the vst3-sys bindings as GPL-3.0. The samples: CC0-1.0.
- Installed: LICENSE.txt, NOTICES.txt.

## History (newest first)

- 2.0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
