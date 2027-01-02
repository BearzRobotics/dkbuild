# deepfilternet

DeepFilterNet (Hendrik Schröter; MIT OR Apache-2.0): a neural network that removes noise from speech in real time
(DeepFilterNet3, 48 kHz, full band). Written in Rust with tract as the ONNX inference engine. Built here:

- LADSPA `/usr/lib/ladspa/libdeep_filter_ladspa.so`, labels `deep_filter_mono` and `deep_filter_stereo`, with the
  low-latency DeepFilterNet3 model compiled in. EasyEffects' "Deep Noise Remover" effect is this plugin: EasyEffects
  8.4.0 opens `libdeep_filter_ladspa.so` (label `deep_filter_stereo`) from LADSPA_PATH or /usr/local/lib/ladspa,
  /usr/lib/ladspa, /usr/lib64/ladspa (src/deepfilternet.cpp, src/ladspa_wrapper.cpp) and shows the effect as
  unavailable without it. PipeWire's filter-chain, Audacity 3, Ardour, Carla and LMMS load it as a LADSPA plugin too.
- `/usr/bin/deep-filter`: denoises WAV files (`deep-filter -o OUTDIR FILE.wav`), with the DeepFilterNet3 model
  compiled in.

The Python package (pyDF, pyDF-data, the DeepFilterNet training code) and the df-demo GUI are not built: they are
for training and research, and the GUI is a demo.

## Source

Tag v0.5.6 (2023-08-31, the latest release; upstream has tagged nothing since). The tag archive (99 MB) carries the
network weights in models/ (ONNX exports in tar.gz): the plugin compiles in DeepFilterNet3_ll_onnx.tar.gz (35 MB,
`include_bytes!` in libDF/src/tract.rs), the command DeepFilterNet3_onnx.tar.gz (7.7 MB). No model is downloaded at
build or run time. README: "All code in this repository is dual-licensed" MIT or Apache-2.0; the weights are in the
same repository under that statement.

## Crates (cargodeps, files/Cargo.lock)

All crates are vendored at fetch time from the lock (cargodeps). The workspace lock covers pyDF (pyo3), pyDF-data
(hdf5, from git: aldanor/hdf5-rust rev 26046fb) and the demo as well, so the vendored set is large (about 520 crates,
some 900 MB unpacked on the host, hdf5-src included), though the build compiles only what the plugin and the command
use.

files/Cargo.lock is the release's Cargo.lock with one change, made with `cargo update -p time --precise 0.3.37`:
time 0.3.28 does not compile with a current rustc (`error[E0282]: type annotations needed for Box<_>`, the known
break with Rust 1.80+; checked on the host with rustc 1.101.0). time comes in through liquid-core, a build dependency
of tract-linalg. The update moves time 0.3.28 → 0.3.37, time-core 0.1.1 → 0.1.2, time-macros 0.2.14 → 0.2.19,
deranged 0.3.8 → 0.3.11, and adds num-conv 0.1.0 and powerfmt 0.2.1; every Cargo.toml range is unchanged. The
`cargolock=.` option puts it in place of the release's before vendoring (as the dirble recipe does).

Checked on the host (x86_64-unknown-linux-musl, rustc 1.101.0), offline against crates vendored from that lock:
`cargo check --release -p deep-filter-ladspa` and `cargo check --release -p deep_filter --features
tract,bin,wav-utils,transforms --bin deep-filter` both finish without errors (with the release's own lock the first
fails in `time`). Checked, not built or linked.

## Build choices

- Features as upstream's release builds: the LADSPA crate's defaults (default-model-ll); the command with
  `tract,bin,wav-utils,transforms`. Not built: the LADSPA plugin's optional `dbus` feature (a session-bus interface
  to change the attenuation limit while it runs), which upstream's releases leave off too; EasyEffects and PipeWire
  set the controls themselves. Maintainer's call if wanted (`--features dbus`; its crates are vendored already).
- jemalloc: libDF's `use-jemalloc` feature takes jemallocator only where `target_env != "musl"`, so on FenrirOS the
  plugin uses the system allocator. Nothing to change.
- No -C target-cpu in the tree; tract and rustfft choose AVX/FMA kernels at run time by CPU detection. Plain x86-64.
- Release profile: upstream's (opt-level 3, thin LTO).
- `check`: runs the built command over upstream's assets/noisy_snr0.wav (speech at 0 dB SNR) and checks that it
  writes a WAV of about the same size.

## Using it (nothing is set up by the package)

- **EasyEffects**: add the "Deep Noise Remover" effect to the microphone (input) chain. easyeffects lists this
  package in its rundeps (its NOTES.md).
- **A denoised microphone for every program**: /usr/share/doc/deepfilternet/examples/deepfilter-mono-source.conf is
  upstream's PipeWire filter-chain config (its plugin path is already /usr/lib/ladspa/libdeep_filter_ladspa.so).
  Copy it to ~/.config/pipewire/filter-chain.conf.d/ and run `pipewire -c filter-chain.conf`, as its comments say;
  the stereo-sink example denoises what programs play. The package installs no config and starts nothing.
- The "Attenuation Limit (dB)" control limits how much noise is removed (100 = no limit; 6-12 light, 18-24 medium).

## AppStream add-on (files/org.fenriros.plugins.DeepFilterNet.metainfo.xml)

Extends `com.github.wwmm.easyeffects`, `org.audacityteam.Audacity3` (LADSPA; Audacity 4 has none), `ardour9`,
`carla` and `lmms`. Keywords: voice, vocals, microphone, noise, denoise, noise suppression, noise reduction, speech
enhancement, deep learning, singing, podcast, pipewire, ladspa.

## Licences

MIT OR Apache-2.0 (LICENSE-MIT, LICENSE-APACHE), code and, by the README's statement, the weights. The vendored
crates are statically linked; their licences are those of the crates (MIT, Apache-2.0, BSD, Unicode, Zlib, ...).

## History (newest first)

- 0.5.6 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
