# Audio plugins and add-ons: what exists, what can be packaged (2027-01-01)

This is the list of every audio plugin and add-on for FenrirOS's music apps that we could find and that is
official or commonly used: plugins for the LV2/VST3/CLAP/LADSPA/DSSI hosts (Ardour, Carla, LMMS through Carla,
Gjallar, Audacity, EasyEffects, Qtractor), Vamp plugins for Sonic Visualiser, Tony and Audacity, and add-ons for
Audacity, MuseScore, Praat, Hydrogen and Guitarix, plus content (soundfonts, SFZ libraries, drum kits). It was
made at the maintainer's request ("every plugin for these tools that we can package, official or commonly used,
even if unofficial"), with voice and singing first.

The rules that decide the Status column:

- **Releases only.** A project with no release tag or tarball is "snapshot-only: needs opt-in": it can be
  packaged only if the maintainer opts it in (AGENTS.md rule 6).
- **Built from source.** Closed-source or non-redistributable software is "not packageable", whatever it costs.
  Content (samples, models, presets) needs a licence that allows redistribution.
- **Offline builds.** Git submodules, CMake FetchContent downloads and model files become pinned `source`
  entries. "Bundled JUCE/DPF (submodule)" in the build column means that: the framework is not a separate
  package, but every submodule is a source entry.

Facts (licence, latest release, build system) were taken from each upstream's repository, release page or
download directory on 2027-01-01 (GitHub API, tags, release assets; Arch's package groups for cross-checking).
Nothing here has been built. "Missing deps" lists dependencies that are not in `packages/` today; "none" means
every dependency is in the tree. Where a licence or version is marked "unverified", it came from a secondary
source (Arch's PKGBUILD or GitHub's licence detection) and should be read from the tarball when the recipe is
written.

Status values: **in tree** (recipe committed), **in progress** (being written now), **to write**,
**snapshot-only: needs opt-in**, **not packageable: reason**, **decision: reason** (packageable, but the
maintainer has to choose first; see the last section).

Already in the tree and not repeated below except where a plugin lives inside them: ardour, audacity, musescore,
praat, sonic-visualiser, tony, carla, lmms, gjallar, rosegarden, qsynth, fluidsynth, hydrogen (+3 drumkits),
guitarix (+guitarix-lv2), easyeffects, qpwgraph, surge-xt, lsp-plugins, x42-plugins, zam-plugins,
dragonfly-reverb, calf, mda-lv2, rubberband, rnnoise, libgig, vamp-plugin-sdk, vamp-plugin-pyin,
vamp-plugin-aubio, soundfont-*, ultrastar-songs-*. In progress: dexed, vitalium (+presets), tal-noisemaker,
helm-synth, odin2, sfizz, sfizz-ui, geonkick, cardinal, vaporizer2, drumgizmo (+kits), airwindows-lv2.

## Voice and pitch

Noise removal for the microphone, pitch correction (autotune), harmonizers, vocoders, tuners, time-stretch.

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| x42-plugins (fat1, tuna) | x42 Autotune (fat1) and tuner (tuna), LV2 + JACK apps | https://github.com/x42/x42-plugins | GPL-2.0-or-later / GPL-3.0 | 20260908 | in tree | none |
| rubberband (LV2/LADSPA/Vamp) | Rubber Band pitch shifter as LV2/LADSPA plugins, plus its Vamp plugin | https://breakfastquay.com/rubberband | GPL-2.0-or-later | 4.0.0 | in tree (built because meson's `auto` finds lv2, ladspa-sdk, vamp-plugin-sdk; making them `enabled` would stop them dropping silently) | none |
| mda-lv2 (Vocoder, TalkBox), calf (Vocoder), lsp-plugins | vocoders and pitch tools inside suites already packaged | — | — | — | in tree | none |
| noise-suppression-for-voice | RNNoise real-time voice denoiser, LV2/LADSPA/VST3/VST2 | https://github.com/werman/noise-suppression-for-voice | GPL-3.0-or-later | v1.22 2026-10-25 | to write | none (bundled JUCE 7, own rnnoise copy, submodules) |
| noise-repellent | spectral noise reduction (learns a noise profile), LV2/VST3; 0.5.0 is a JUCE rewrite | https://github.com/lucianodato/noise-repellent | GPL-3.0-or-later | v0.5.0 2026-12-13 | to write (cmake, `USE_SYSTEM_SPECBLEACH=ON`, pinned JUCE 8.0.15) | libspecbleach |
| libspecbleach | spectral noise-reduction C library (noise-repellent's engine) | https://github.com/lucianodato/libspecbleach | LGPL-2.1 | v0.5.0 2026-12-13 | to write (meson; fftw) | none |
| deepfilternet | DeepFilterNet3 neural speech denoiser: LADSPA plugin, `deep-filter` CLI; EasyEffects uses the LADSPA plugin | https://github.com/Rikorose/DeepFilterNet | MIT OR Apache-2.0 (code and weights) | v0.5.6 2023-08-31 | to write (cargo, vendored crates; 36 MB model in the tarball) | none |
| speech-denoiser | older RNNoise LV2 (noise-repellent's predecessor) | https://github.com/lucianodato/speech-denoiser | LGPL-3.0 | no releases — snapshot only (2021-10) | snapshot-only: needs opt-in; unmaintained | none |
| noisetorch | NoiseTorch-ng: RNNoise virtual microphone for PipeWire | https://github.com/noisetorch/NoiseTorch | GPL-3.0 | v0.12.2 2022-06-17 | to write (Go; needs `setcap CAP_SYS_RESOURCE`) | none |
| talentedhack | Autotalent-based autotune with MIDI pitch and formant correction, LV2 | https://github.com/jeremysalwen/TalentedHack | GPL-2.0-or-later AND GPL-3.0-or-later | v1.92 2022-02-14 | to write; unmaintained since 2022 (make, C99, fftw) | none |
| autotalent | Tom Baran's original autotune, LADSPA | http://tombaran.info/autotalent.html | GPL-2.0-or-later | 0.2 2012-06-14 | to write; unmaintained since 2010 | none |
| zita-at1 | Fons Adriaensen's autotuner, JACK app | https://kokkinizita.linuxaudio.org/linuxaudio/zita-at1-doc/quickguide.html | GPL-3.0-or-later | 0.8.2 2024-04-28 | to write | clthreads, clxclient |
| zita-lv2 | Fons Adriaensen's LV2 set: zita-at2 (autotune), zita-eq1, zita-dpl1 | https://kokkinizita.linuxaudio.org/linuxaudio/downloads/ | GPL-3.0 | unversioned `zita-lv2-source.tar.xz`, dated 2026-11-18 | decision: no version number, the tarball is replaced in place | none |
| vocproc | VocProc: pitch shift, pitch correction, robotize, vocoder, LV2 | https://hyperglitch.com/dev/VocProc | GPL-2.0-or-later | 0.2.1 2016-12-28 | to write; unmaintained (low value: needs two dead libraries) | gtkmm2.4, lv2-c++-tools |
| lv2vocoder | Nedko Arnaudov's vocoder, LV2 | https://sources.debian.org/src/lv2vocoder/1-6/ | GPL-2.0-only | 1 (only Debian's orig tarball; upstream gna.org is gone) | decision: Debian tarball as the source | none |
| mod-pitchshifter | MOD Harmonizer, Harmonizer2, HarmonizerCS, 2Voices, Capo, SuperCapo, Drop, SuperWhammy, LV2 | https://github.com/mod-audio/mod-pitchshifter | "GPL" (no version, no licence file) | no releases — snapshot only (2026-10) | snapshot-only: needs opt-in; licence unclear | armadillo |
| mod-splice-shifter | low-latency pitch shifter, LV2 | https://github.com/mod-audio/mod-splice-shifter | MIT | no releases — snapshot only (2026-11) | snapshot-only: needs opt-in | none |
| socalabs-voc | Socalabs Voc, a vocal-tract singing synthesizer (Pink Trombone lineage, not a vocoder), VST3/LV2/CLAP | https://github.com/FigBug/Voc | LGPL-2.1 | v1.1.10 2026-08-18 | to write (bundled JUCE + Gin) | none |
| transformant | igorski Transformant formant filter, VST3 | https://github.com/igorski/transformant | MIT | 1.1.0 2026-09-01 | to write | vst3sdk |
| paulxstretch | PaulXStretch extreme time-stretch (slow a phrase right down), app + VST3 | https://github.com/essej/paulxstretch | GPL-3.0-or-later (with app-store exception) | v1.6.0 2022-06-16 | to write; unmaintained since 2022 (JUCE vendored in deps/) | none |
| pvoc | phase-vocoder time-stretch, LADSPA + CLI | http://quitte.de/dsp/pvoc.html | GPL-2.0 | 0.1.12 2008-01-15 | to write; unmaintained | none |
| stomptuner | brummer10 strobe-style tuner, LV2/VST3/CLAP (DPF) | https://github.com/brummer10/StompTuner | GPL-3.0-or-later | v0.5 2024-06-08 | to write | none |
| xtuner | brummer10 standalone JACK tuner (gxtuner's successor) | https://github.com/brummer10/XTuner | GPL-2.0 | v1.0 2020-09-28 | to write | none |
| gxtuner | brummer10's old JACK tuner | https://github.com/brummer10/gxtuner | GPL-2.0 | v3.0 2017-12-17 | not packageable: archived, replaced by xtuner | — |
| (TAL-Vocoder-2) | vocoder, part of distrho-ports (Effects: suites) | — | — | — | see distrho-ports | — |
| graillon, mautopitch, gsnap | popular free-of-charge autotune plugins | vendors' sites | proprietary | — | not packageable: closed source | — |

## Analysis (Vamp plugins and hosts)

Vamp plugins run in Sonic Visualiser, Tony, Audacity (Analyze menu), sonic-annotator and Partiels. Several
c4dm/cannam repositories fetch qm-dsp, bqvec or constant-q-cpp at build time with `repoint`; those become pinned
sources, and the pins to copy are in vamp-plugin-pack's `repoint-lock.json`. code.soundsoftware.ac.uk is retired:
GitHub is upstream now.

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| vamp-plugin-pyin | pYIN pitch and note tracking (Tony's engine) | — | — | — | in tree | none |
| vamp-plugin-aubio | aubio onsets, pitch, tempo | — | — | — | in tree | none |
| vamp-example-plugins | SDK examples (onsets, tempo, centroid) | https://github.com/vamp-plugins/vamp-plugin-sdk | BSD-3-Clause-like | — | in tree (installed by vamp-plugin-sdk) | none |
| vamp-plugin-qm | Queen Mary set: key, tempo, beats, onsets, segmenter, chromagram, MFCC, note transcription | https://github.com/c4dm/qm-vamp-plugins | GPL-2.0-or-later | v1.8.0 2020-01-27 | to write (qm-dsp at the same tag as a second source) | none |
| vamp-plugin-nnls-chroma | NNLS Chroma, Chordino (chord names), Tuning | https://github.com/c4dm/nnls-chroma | GPL-2.0-or-later | v1.1 2015-10-23 | to write | none |
| vamp-plugin-cepstral-pitchtracker | cepstral f0 and note tracker aimed at singing | https://github.com/cannam/cepstral-pitchtracker | MIT | v1.0 2012-12-06 | to write | none |
| vamp-plugin-expressive-means | articulation, vibrato and portamento analysis of performances | https://github.com/cannam/expressive-means | GPL-2.0-or-later | v1.0.0 2023-07-19 | to write (qm-dsp, pyin sources pinned) | none |
| vamp-plugin-silvet | Silvet polyphonic note transcription | https://github.com/cannam/silvet | GPL-2.0-or-later | v1.1 2015-09-08 | to write (constant-q-cpp, bqvec pinned) | none |
| vamp-plugin-match | MATCH audio alignment (Sonic Visualiser's Align) | https://github.com/c4dm/match-vamp | GPL-2.0-or-later | v1.0 2015-09-09 | to write | none |
| vamp-plugin-tuning-difference | tuning frequency compared with a reference recording | https://github.com/cannam/tuning-difference | GPL-2.0 | no releases — snapshot only (2019-07) | snapshot-only: needs opt-in | none |
| vamp-plugin-constant-q | constant-q-cpp library + Constant-Q and chromagram plugins | https://github.com/cannam/constant-q-cpp | MIT | v1.1 2015-09-08 | to write | none |
| vamp-plugin-tipic | timbre-invariant pitch chroma | https://github.com/cannam/tipic | GPL-2.0-or-later | v1.0 2017-06-20 | to write | none |
| vamp-plugin-segmentino | music structure segmentation | https://github.com/c4dm/segmentino | AGPL-3.0-or-later | v1.0 2013-12-06 | to write (bundled armadillo copy) | none |
| vamp-plugin-bbc | BBC R&D: energy, rhythm, spectral flux, speech/music segmenter | https://github.com/bbcrd/bbc-vamp-plugins | Apache-2.0 | v1.1 2014-06-18 | to write; unmaintained since 2016 | none |
| vamp-plugin-tempogram | tempogram, cyclic tempogram | https://github.com/c4dm/vamp-tempogram | GPL-2.0-or-later | v1.0 2014-10-16 | to write | none |
| vamp-plugin-beatroot | BeatRoot beat tracker | https://github.com/c4dm/beatroot-vamp | GPL-2.0-or-later | v1.0 2013-12-06 | to write | none |
| vamp-plugin-azi | Azi stereo-position visualisation | https://github.com/cannam/azi | MIT | v1.0 2020-03-06 | to write | none |
| vamp-plugin-lossy-encoding-detector | detects audio that was once MP3-encoded | https://github.com/cannam/vamp-lossy-encoding-detector | MIT | v1.0 2025-05-28 | to write (meson) | none |
| vamp-plugin-onsetsds | OnsetsDS onset detector | https://sourceforge.net/projects/vamp/files/vamp-onsetsds-plugin/0.2/ | GPL-2.0-or-later | 0.2 2008-07-09 | to write; unmaintained | none |
| vamp-plugin-libxtract | about 50 low-level features via LibXtract | https://github.com/c4dm/vamp-libxtract-plugins | GPL-2.0-or-later | 0.6.6.20121204 | to write (the 2012 tag may not build against LibXtract 1.6; the Vamp Plugin Pack uses a 2024 commit) | libxtract |
| libxtract | LibXtract feature-extraction library | https://github.com/jamiebullock/LibXtract | Zlib | v1.6.0 2026-11-16 | to write (cmake; fftw) | none |
| vamp-plugin-simple-cepstrum | raw cepstrum outputs | https://github.com/cannam/vamp-simple-cepstrum | MIT | no releases — snapshot only (2020-03) | snapshot-only: needs opt-in | none |
| vamp-plugin-ua | University of Alicante onset detection + polyphonic transcription | https://github.com/cannam/UAVampPlugins | GPL-3.0 | no releases — snapshot only (2024-07) | snapshot-only: needs opt-in | none |
| vamp-plugin-fanchirp | Fan Chirp F0gram pitch salience | https://github.com/cannam/vamp-fanchirp | GPL-3.0 | no releases — snapshot only (2019-12) | snapshot-only: needs opt-in | none |
| vamp-plugin-miredu | MIR.EDU teaching descriptors (MTG) | https://github.com/MTG/miredu | GPL-3.0 | no releases — snapshot only (2016-04) | snapshot-only: needs opt-in; unmaintained | none |
| vamp-plugin-essentia | Essentia algorithms as Vamp plugins | https://github.com/MTG/essentia | AGPL-3.0 | last stable v2.0.1 2014-02-11; only v2.1_beta5 2019-08-03 since | snapshot-only: needs opt-in (beta) | essentia |
| marsyas | Marsyas framework with its Vamp plugins and the IBT beat tracker | https://github.com/marsyas/marsyas | GPL-2.0 | version-0.5.0 2015-02-27 | to write; unmaintained since 2015 | none |
| vamp-plugin-crepe | IRCAM CREPE monophonic pitch tracker (neural; good on voice) | https://github.com/Ircam-Partiels/crepe-vamp-plugin | MIT (model MIT) | 4.2.0 2026-11-24 | to write (heavy: full TensorFlow Lite submodule plus ~10 FetchContent repos; .tflite models as sources) | none (TFLite bundled) |
| vamp-plugin-basic-pitch | IRCAM/Spotify Basic Pitch polyphonic transcription | https://github.com/Ircam-Partiels/basic-pitch-vamp-plugin | MIT (model Apache-2.0) | 1.1.0 2026-11-24 | to write (heavy, same TFLite stack) | none (TFLite bundled) |
| vamp-plugin-whisper | IRCAM Whisper speech-to-text as markers | https://github.com/Ircam-Partiels/whisper-vamp-plugin | MIT (models MIT) | 5.1.0 2026-11-24 | to write (whisper.cpp submodule + patch; 5 ggml models ≈1.3 GB) | none |
| vamp-plugin-mert | MERT music embeddings | https://github.com/cannam/mert-vamp-plugin | MIT code, weights CC-BY-NC-4.0 | v1.01 2025-05-29 | not packageable: model weights are non-commercial | — |
| vamp-plugin-vampy | write Vamp plugins in Python | https://github.com/c4dm/vampy | BSD-style | no releases (2019-12) | not packageable: Python 2 only | — |
| vamp-plugin-mazurka, melodia, hpcp | Mazurka project; MTG Melodia; MTG HPCP | mazurka.org.uk, mtg.upf.edu | proprietary | — | not packageable: no source code (binary only) | — |
| vamp-plugin-pack | one installer for ~25 Vamp plugins | https://github.com/vamp-plugins/vamp-plugin-pack | AGPL-3.0 | v2.0 2024-07-31 | not packageable as such: a binary installer; package the plugins one by one | — |
| sonic-annotator | batch Vamp feature extractor (CLI) | https://github.com/sonic-visualiser/sonic-annotator | GPL-2.0-or-later | sonic-annotator-1.7 2025-05-28 | to write (meson, Qt6; svcore via repoint, pinned) | none |
| sonic-lineup | compare many recordings of one piece: alignment, pitch, chroma | https://github.com/sonic-visualiser/sonic-lineup | GPL-2.0-or-later | v1.1 2020-08-18 | to write (qmake, Qt5; sv libraries and plugins via repoint) | none |
| partiels | IRCAM's Vamp analysis app (host of the IRCAM plugins) | https://github.com/Ircam-Partiels/Partiels | AGPL-3.0 | 3.0.0 2026-12-08 | to write (bundled JUCE) | none |

## Amp and guitar

Neural amp players ship no models; the only redistributable model pack found is GuitarML's ToneLibrary.
User uploads on ToneHunt and musical-artifacts.com, and free IR packs (God's Cab, OwnHammer freebies), carry no
redistribution grant.

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| guitarix, guitarix-lv2 | amp simulator and its LV2 plugins | — | GPL-2.0-or-later | — | in tree | none |
| gxplugins-lv2 | about 44 guitarix-derived pedals and amps (GxPlexi, GxSVT, GxSD1…), LV2 | https://github.com/brummer10/GxPlugins.lv2 | GPL-3.0-or-later | v1.0 2023-01-19 | to write (63 MB source asset with all submodules) | none |
| neural-amp-modeler-lv2 | Neural Amp Modeler (.nam) player, LV2 | https://github.com/mikeoliphant/neural-amp-modeler-lv2 | GPL-3.0 | v0.2.5 2026-12-20 | to write (~8 nested submodules pinned) | none |
| ratatouille-lv2 | NAM + RTNeural model mixer with IR loader, LV2/CLAP + standalone | https://github.com/brummer10/Ratatouille.lv2 | BSD-3-Clause | v0.9.12 2026-11-15 | to write (source asset includes submodules) | none |
| neuralrack | NAM/AIDA model and IR rack, LV2/CLAP/VST3 + standalone | https://github.com/brummer10/NeuralRack | BSD-3-Clause | v0.4.1 2026-08-03 | to write | none |
| aida-x | AIDA DSP neural amp player, LV2/VST3/CLAP + standalone | https://github.com/AidaDSP/AIDA-X | GPL-3.0-or-later | 1.1.1 2026-12-19 | to write (17 MB source asset with DPF, RTNeural) | none |
| proteus | GuitarML neural amp/pedal capture player, LV2/VST3 | https://github.com/GuitarML/Proteus | GPL-3.0 | v1.2 2023-01-05 | to write; unmaintained since 2023 (JUCE 6 submodules) | none |
| guitarml-tonelibrary | GuitarML/Proteus tone models (data) | https://github.com/GuitarML/ToneLibrary | GPL-3.0 | v1.0 2022-10-11 | to write | none |
| smartguitaramp | GuitarML neural amp, LV2/VST3 | https://github.com/GuitarML/SmartGuitarAmp | Apache-2.0 | v1.3 2022-08-31 | to write; unmaintained | none |
| smartguitarpedal | GuitarML neural pedal, LV2/VST3 | https://github.com/GuitarML/SmartGuitarPedal | Apache-2.0 | v1.5 2022-10-05 | to write; unmaintained | none |
| chameleon | GuitarML vintage neural amp, LV2/VST3 | https://github.com/GuitarML/Chameleon | GPL-3.0 | v1.2.0 2022-08-30 | to write; unmaintained | none |
| ts-m1n3 | GuitarML TS-9 neural clone, LV2/VST3 | https://github.com/GuitarML/TS-M1N3 | GPL-3.0 | v1.2.0 2022-08-30 | to write; unmaintained | none |
| princepedal | GuitarML Prince of Tone pedal, LV2/VST3 | https://github.com/GuitarML/PrincePedal | GPL-3.0 | v1.0 2022-12-31 | to write; unmaintained | none |
| smartamppro | GuitarML amp capture plugin | https://github.com/GuitarML/SmartAmpPro | GPL-3.0 | v1.0 2021-03-13 | to write; unmaintained (training needs TensorFlow) | none |
| byod | ChowDSP build-your-own guitar distortion, LV2/VST3/CLAP | https://github.com/Chowdhury-DSP/BYOD | GPL-3.0 | v1.3.0 2024-03-16 | to write (10 submodules) | none |
| kpp | Kapitonov Plugins Pack: tubeAmp, distortion, fuzz, gate, LV2/LADSPA (Faust) | https://github.com/olegkapitonov/Kapitonov-Plugins-Pack | GPL-3.0 | 1.2.1 2020-05-25 | to write; unmaintained since 2020 | faust |
| tonetwistplugs | brummer10 pedals: CollisionDrive, MetalTone, Rumor, BoobTube, TubeScreamer, ValveCaster, LV2/VST3/CLAP | https://github.com/brummer10/ToneTwistPlugs | GPL-2.0 (SPDX headers, no licence file) | v0.8 2024-06-08 | to write (replaces the separate MetalTone and CollisionDrive repos) | none |
| fatfrog-lv2 | high-gain amp, LV2 | https://github.com/brummer10/FatFrog.lv2 | 0BSD | v1.0 2020-07-14 | to write | none |
| impulseloader | mono IR convolution loader, LV2/CLAP | https://github.com/brummer10/ImpulseLoader | BSD-3-Clause (SPDX headers, no licence file) | v0.4 2025-02-13 | to write | none |
| toneshifteq | 12-band spectral EQ, LV2/CLAP/VST3 + standalone | https://github.com/brummer10/ToneShiftEQ | BSD-3-Clause | v1.3.0 2026-10-08 | to write | none |
| melmatcheq-lv2 | 26-band Mel profiling EQ, LV2 | https://github.com/brummer10/MelMatchEQ.lv2 | GPL-2.0 | v0.1 2020-11-02 | to write; archived | none |
| gxmatcheq-lv2 | matching EQ, LV2 | https://github.com/brummer10/GxMatchEQ.lv2 | GPL-3.0 | V0.1 2019-10-15 | to write; unmaintained | none |
| neuralrecord | records re-amp input/output for training NAM/AIDA models, LV2 | https://github.com/brummer10/neuralrecord | unclear (GitHub: NOASSERTION) | v0.1.9 2023-11-25 | decision: licence to confirm | none |
| rakarrack-plus | guitar multi-effects rack, standalone + LV2 of every effect | https://github.com/Stazed/rakarrack-plus | GPL-2.0 | 1.4.1 (tag) 2026-03-21 | to write (uses fltk) | none |
| rkrlv2 | older Rakarrack LV2 port | https://github.com/ssj71/rkrlv2 | GPL-2.0 | beta_3 2019-10-15 only | snapshot-only: needs opt-in; superseded by rakarrack-plus | none |
| tamgamp-lv2 | sadko4u amp sim from guitarix models, LV2 | https://github.com/sadko4u/tamgamp.lv2 | LGPL-3.0 | no releases — snapshot only (2020-06) | snapshot-only: needs opt-in | none |
| schrammel-ojd | Schrammel OJD overdrive pedal, VST3 only on Linux | https://github.com/JanosGit/Schrammel_OJD | GPL-3.0 | 0.9.9 2026-12-12 | written (2027-01-02) | none |
| guitarix-vst | guitarix as a VST3 | https://github.com/brummer10/guitarix.vst | GPL (no licence file) | v0.5 2025-03-07 | to write (low value: guitarix-lv2 is in tree) | none |
| neural-amp-modeler-ui | GUI for NAM LV2 | https://github.com/brummer10/neural-amp-modeler-ui | none stated | no releases | not packageable: no licence | — |
| neuralampmodelerplugin | the official NAM plugin (iPlug2) | https://github.com/sdatkinson/NeuralAmpModelerPlugin | MIT | v0.8.2 2026-12-10 | not packageable: no Linux build (upstream points Linux users to the LV2) | — |
| tonehunt / guitarix online presets | user-uploaded NAM captures and guitarix presets | https://tonehunt.org, https://musical-artifacts.com | per upload | — | not packageable: no bulk redistribution licence | — |

## Synths

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| surge-xt | Surge XT | — | GPL-3.0 | — | in tree | none |
| dexed, vitalium, helm-synth, odin2, vaporizer2, tal-noisemaker, cardinal | DX7 FM; Vital fork; Helm; Odin 2; Vaporizer2; TAL-NoiseMaker; VCV-based modular | — | GPL | — | in progress | — |
| zynaddsubfx | ZynAddSubFX additive/subtractive/PAD synth with its banks, LV2/VST2/DSSI/standalone (FLTK UI) | https://github.com/zynaddsubfx/zynaddsubfx | GPL-2.0-or-later | 3.0.6 2022-01-22 (tarball on SourceForge) | to write | mxml |
| zyn-fusion | Zyn-Fusion UI for ZynAddSubFX (mruby-zest) | https://github.com/mruby-zest/mruby-zest-build | LGPL-2.1 | 3.0.2 2017-07-21, snapshots since (2026-09) | snapshot-only: needs opt-in (~20 mruby gem submodules) | none |
| yoshimi | Yoshimi, ZynAddSubFX fork, LV2 + standalone | https://github.com/Yoshimi/yoshimi | GPL-2.0-or-later | 2.3.6.6 2026-11-23 | to write | mxml |
| amsynth | analogue-modelling subtractive synth, LV2/VST/DSSI/standalone | https://github.com/amsynth/amsynth | GPL-2.0-or-later | release-2.0.1 2026-11-21 | to write (2.0 UI uses bundled JUCE) | none |
| setbfree | tonewheel organ (B3 + Leslie), LV2 + JACK | https://github.com/pantherb/setBfree | GPL-2.0-or-later | v0.8.17 2026-09-07 | to write | none |
| samplv1 | rncbc polyphonic sampler synth, LV2 + JACK (Qt6) | https://github.com/rncbc/samplv1 | GPL-2.0-or-later | v1.5.3 2026-12-16 | to write | none |
| synthv1 | rncbc subtractive synth, LV2 + JACK (Qt6) | https://github.com/rncbc/synthv1 | GPL-2.0-or-later | v1.5.3 2026-12-16 | to write | none |
| padthv1 | rncbc PADsynth synth, LV2 + JACK (Qt6) | https://github.com/rncbc/padthv1 | GPL-2.0-or-later | v1.5.3 2026-12-16 | to write | none |
| ob-xf | OB-Xf, open continuation of OB-Xd (Oberheim OB-X), LV2/VST3/CLAP | https://github.com/surge-synthesizer/OB-Xf | GPL-3.0 | v1.1.2 2026-12-26 | to write (bundled JUCE 8) | none |
| ob-xd | discoDSP OB-Xd | https://github.com/reales/OB-Xd | none (repository is now a README) | v2.20 2026-08-18 (binary) | not packageable: source withdrawn, OB-Xd 3 closed | — |
| obxd | 2DaT's original Obxd | https://github.com/2DaT/Obxd | GPL-3.0 | no releases — snapshot only (2014-10) | snapshot-only: needs opt-in; superseded by ob-xf | none |
| six-sines | small FM/PM synth, CLAP/VST3/standalone | https://github.com/baconpaul/six-sines | MIT | v1.2.1 2026-07-20 | to write | none |
| monique | Monique monosynth (Surge team), LV2/VST3/CLAP | https://github.com/surge-synthesizer/monique-monosynth | GPL-3.0-or-later OR MIT | only "Nightly" tags | snapshot-only: needs opt-in | none |
| ripplerx | physically modelled percussion, LV2/VST3/(no CLAP upstream) | https://github.com/tiagolr/ripplerx | GPL-3.0 | v1.5.20 2026-12-01 | to write | none |
| jc303 | TB-303 emulation (Open303), LV2/VST3/CLAP | https://github.com/midilab/jc303 | GPL-3.0 | v0.14.1 2026-11-24 | to write | none |
| ultramaster-kr106 | Roland Juno-106 emulation, LV2/VST3/CLAP | https://github.com/kayrockscreenprinting/ultramaster_kr106 | GPL-3.0-only | v2.5.13 2026-05-07 | to write | none |
| adlplug | ADLplug + OPNplug (OPL3 / OPN2 FM chips), LV2/VST/standalone | https://github.com/jpcima/ADLplug | BSL-1.0 (chip libraries LGPL-3/GPL-3) | v1.0.2 2020-08-05 | to write; unmaintained since 2023 | none |
| string-machine | virtual-analogue string ensemble, LV2/VST (DPF) | https://github.com/jpcima/string-machine | BSL-1.0 | v0.1.0 2019-07-15 | to write; unmaintained | none |
| tunefish | Tunefish4 virtual analogue, VST/standalone | https://github.com/paynebc/tunefish | GPL-3.0 | RELEASE_4_2_0 2018-05-04 | to write; unmaintained (JUCE 5) | none |
| js80p | subtractive/FM synth, VST3 | https://github.com/attilammagyar/js80p | GPL-3.0 | v4.1.1 2026-07-05 | to write | none |
| spectmorph | morphing instrument synth, LV2/CLAP/VST | https://github.com/swesterfeld/spectmorph | LGPL-2.1-or-later | 0.6.1 2023-11-01 (1.0.0-beta3 is a beta) | to write (instrument set is a separate ~100 MB download, size not measured) | none |
| gmsynth-lv2 | x42 General MIDI synth (with its own SF2), LV2 | https://github.com/x42/gmsynth.lv2 | GPL-2.0-or-later | v0.6.4 2026-01-25 | to write (not in the x42-plugins tarball) | none |
| xmonk-lv2 | sax-like physical model, LV2 | https://github.com/brummer10/Xmonk.lv2 | 0BSD (unverified) | 0.4 2019-12-03 | to write | none |
| fluida-lv2 | FluidSynth soundfont player as an LV2 instrument | https://github.com/brummer10/Fluida.lv2 | GPL-2.0 | v0.9.6 2026-11-02 | to write | none |
| socalabs-synths | Socalabs SID, PAPU (Game Boy), SN76489, RP2A03 (NES), Wavetable, Organ | https://github.com/FigBug/ | GPL-3.0 / GPL-2.0 / LGPL-2.1 / BSD-3-Clause per repo | e.g. Wavetable v1.0.37 2026-10-07 | to write (6 repos) | none |
| gearmulator | Osirus/OsTIrus/Vavra/Xenia (Virus, microQ, XT, Nord emulators), LV2/VST3/CLAP | https://github.com/dsp56300/gearmulator | GPL-3.0 | 2.2.32 2026-12-24 | decision: useless without firmware ROMs the user must supply | none |
| firefly-synth | Firefly Synth, CLAP/VST3 | https://github.com/sjoerdvankreel/firefly-synth | GPL-3.0 | v1.9.9 2024-11-12 | to write; archived | none |
| octasine | 4-operator FM synth (Rust), CLAP/VST2 | https://github.com/greatest-ape/OctaSine | AGPL-3.0 | v0.9.1 2024-07-03 | to write (vendored crates) | none |
| onetrick-plugins | Punk Labs OneTrick BBoi/CHONK/Cryptid/Keys/Simian/Urchin (Rust, nih-plug), CLAP/VST3 | https://punklabs.com/ | GPL-3.0-or-later | v1.0.0 source zips (2024-11) | written (SIMIAN 1.1.0 left out: SIMIAN2 replaces it) | none |
| bharvestr | sjaehn granular synth, LV2 | https://github.com/sjaehn/BHarvestr | GPL-3.0 | no releases — snapshot only (2021-05) | snapshot-only: needs opt-in | none |
| triceratops | polyphonic subtractive synth, LV2 | https://github.com/thunderox/triceratops | GPL-3.0 | no releases — snapshot only (2026-10) | snapshot-only: needs opt-in | none |
| sorcer | OpenAV wavetable synth, LV2 | https://github.com/openAVproductions/openAV-Sorcer | GPL-3.0 | release-1.1.3 2016-12-24 | to write; unmaintained | ntk |
| aeolus | Fons Adriaensen's pipe-organ synth, with its stops | https://kokkinizita.linuxaudio.org/linuxaudio/aeolus/ | GPL-3.0 | 0.10.4 2022-05-10 (+ stops-0.4.0) | to write (two recipes: aeolus, aeolus-stops) | clthreads, clxclient, zita-alsa-pcmi |
| foo-yc20 | Yamaha YC-20 combo organ, LV2 + JACK | https://github.com/sampov2/foo-yc20 | BSD-3-Clause/GPL mix (read COPYING) | 1.3.0 2015-05-20 | to write; unmaintained (pre-generated Faust C++, gtk+2) | none |
| hexter | Yamaha DX7 emulation, DSSI | https://github.com/theabolton/hexter | GPL-2.0-or-later | version_1.1.1 2021-01-02 | to write | none |
| whysynth | versatile DSSI synth | https://github.com/theabolton/whysynth | GPL-2.0-or-later | 20170701 | to write; unmaintained | none |
| xsynth-dssi | classic analogue-style DSSI synth | https://sourceforge.net/projects/dssi/files/xsynth-dssi/ | GPL-2.0-or-later | 0.9.4 2010-09-23 | to write; unmaintained | none |
| nekobee | TB-303-style DSSI synth | https://github.com/gordonjcp/nekobee | GPL-2.0-or-later | 0.1.8 2010-09-12 | to write; unmaintained (old waf, may need python2) | none |
| phasex | phase-modulation synth | https://github.com/williamweston/phasex | GPL-3.0 | 0.14.97 2013-01-13 | to write; unmaintained | none |
| minicomputer | 8-voice JACK synth | https://sourceforge.net/projects/minicomputer/ | GPL-3.0 | 1.41 2010-01-31 | to write; unmaintained (scons) | none |
| horgand | FM organ, JACK | https://sourceforge.net/projects/horgand.berlios/ | GPL-2.0 | 1.14 (~2010) | to write; unmaintained | none |
| bristol | vintage synth emulations | https://sourceforge.net/projects/bristol/ | GPL-3.0 | 0.60.11 (~2013) | to write; unmaintained | none |
| din | DIN Is Noise microtonal synth | https://dinisnoise.org/ | GPL-2.0-only | 65 (unverified) | to write | none |
| ams | AlsaModularSynth (Qt5) | http://alsamodular.sourceforge.net/ | GPL-2.0-only | 2.2.1 (unverified) | to write | none |
| bespokesynth | Bespoke modular synth and live-coding environment; hosts VST3/LV2 | https://github.com/BespokeSynth/BespokeSynth | GPL-3.0-or-later | v1.3.0 2024-12-22 | to write (8 submodules, pybind11) | none |
| vcv-rack | VCV Rack 2 Free | https://github.com/VCVRack/Rack | GPL-3.0-or-later with plugin exception; component graphics CC-BY-NC-4.0 | v2.6.6 2025-11-04 | decision: non-commercial graphics, online plugin library; Cardinal covers the use | none |
| linuxsampler | GIG/SFZ/SF2 sampler engine, LV2/DSSI | https://www.linuxsampler.org/ | GPL-2.0 with a no-commercial-use clause | 2.5.0 2026-08-05 | decision: the clause makes it non-free | liblscp |
| tyrell-n6, zebralette, synth1, vital (original) | u-he, Ichiro Toda, Matt Tytel freeware | — | proprietary | — | not packageable: closed source | — |

## Samplers and drums

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| hydrogen, lsp-plugins (samplers) | drum machine; LSP sampler/trigger plugins | — | — | — | in tree | none |
| sfizz, sfizz-ui, drumgizmo, geonkick | SFZ player; drum sampler; percussion synth | — | — | — | in progress | — |
| drumkv1 | rncbc drum-kit sampler, LV2 + JACK (Qt6) | https://github.com/rncbc/drumkv1 | GPL-2.0-or-later | v1.5.3 2026-12-16 | to write | none |
| avldrums-lv2 | x42 AVL drum sampler with five kits (Black Pearl, Blonde Bop, Red Zeppelin…), LV2 | https://github.com/x42/avldrums.lv2 | GPL-2.0 (kits CC-BY-SA) | v0.7.6 2026-09-07 | to write (not in the x42-plugins tarball; ~150 MB of kits in git; robtk submodule) | none |
| liquidsfz | SFZ sampler library, LV2 + JACK CLI | https://github.com/swesterfeld/liquidsfz | MPL-2.0 | 0.4.2 2026-10-20 | to write | none |
| drumlabooh | drum sampler that loads Hydrogen, SFZ and its own kits, LV2/VST3 | https://github.com/psemiletov/drumlabooh | GPL-3.0 | 15.0.0 2026-12-31 | to write (JUCE 9.0.7 via FetchContent, pinned) | none |
| drumlabooh-kits | drum_sklad: about 40 drum kits for Drumlabooh | https://github.com/psemiletov/drum_sklad | public domain | 8.0.0 2026-12-31 | to write (~320 MB) | none |
| drumrox | older LV2 drum sampler (DrMr fork) for Hydrogen kits | https://github.com/psemiletov/drumrox | GPL-3.0 | 3.3.1 2024-09-12 | to write (replaced by drumlabooh; low priority) | none |
| drmr | DrMr Hydrogen-kit sampler, LV2 | https://github.com/nicklan/drmr | GPL-3.0 | no releases — snapshot only (2023-05) | snapshot-only: needs opt-in | none |
| chow-kick | ChowDSP kick-drum synth, LV2/VST3/CLAP | https://github.com/Chowdhury-DSP/ChowKick | BSD-3-Clause | v1.2.0 2023-01-16 | to write | none |
| ninjas2 | sample slicer, LV2/VST/JACK | https://github.com/clearly-broken-software/ninjas2 | GPL-3.0 | v0.2.0 2020-01-17 | to write; archived | none |
| loopino | brummer10 creative sampler, CLAP/VST2 + standalone | https://github.com/brummer10/Loopino | BSD-3-Clause | v0.9.6 2026-02-01 | to write | none |
| fabla | OpenAV 16-pad drum sampler, LV2 | https://github.com/openAVproductions/openAV-Fabla | GPL-2.0 | release-1.4 2023-03-23 | to write | ntk |
| fabla2 | OpenAV Fabla 2, LV2 | https://github.com/openAVproductions/openAV-Fabla2 | GPL-2.0 | no releases — snapshot only (2024-08) | snapshot-only: needs opt-in | none |
| polyphone | SF2/SF3/SFZ soundfont editor | https://github.com/davy7125/polyphone | GPL-3.0 | 2.8.0 2027-01-01 | to write | none |
| swami | SF2 instrument editor | https://github.com/swami/swami | GPL-2.0-only | v2.2.2 2021-01-23 | to write | libinstpatch, libgnomecanvas |
| libinstpatch | instrument-file library (SF2, DLS, GIG) | https://github.com/swami/libinstpatch | LGPL-2.1-only | v1.1.8 2026-10-18 | to write | none |
| shortcircuit-xt | Surge team sampler, CLAP/VST3 | https://github.com/surge-synthesizer/shortcircuit-xt | MIT (GPL-3.0 as built) | only "Nightly" | snapshot-only: needs opt-in | none |
| qsampler | Qt front end for LinuxSampler | https://github.com/rncbc/qsampler | GPL-2.0 | v1.0.3 2026-08-14 | decision: only with linuxsampler | liblscp, linuxsampler |
| gigedit | GigaStudio instrument editor | https://www.linuxsampler.org | GPL-2.0 | 1.3.0 | decision: only with linuxsampler | linuxsampler |
| petri-foo | Specimen-fork sampler | https://github.com/petri-foo/Petri-Foo | GPL-2.0 | no releases — snapshot only (2022-05) | snapshot-only: needs opt-in; unmaintained | libgnomecanvas |
| sitala | Decomposer's drum sampler | https://decomposer.de/sitala/ | proprietary | 3.0.0 2026-12-21 | not packageable: closed-source paid product | — |
| decent-sampler | sampler player | https://www.decentsamples.com | proprietary | — | not packageable: closed | — |

## Effects

### Suites (many effect kinds in one package)

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| lsp-plugins, x42-plugins, zam-plugins, calf, mda-lv2, dragonfly-reverb | — | — | — | — | in tree | none |
| airwindows-lv2 | Airwindows effects | — | MIT | — | in progress | — |
| swh-plugins | Steve Harris LADSPA suite, about 90 plugins | https://github.com/swh/ladspa | GPL-2.0-or-later | v0.4.17 2016-11-01 | to write; unmaintained since 2016 | none |
| swh-lv2 | LV2 port of the SWH suite | https://github.com/swh/lv2 | GPL-3.0 (unverified) | v1.0.16 2016-01-04 | to write; unmaintained | none |
| caps-plugins | C* Audio Plugin Suite: amps, cabinet, compressor, EQ, phaser, reverb, LADSPA | http://quitte.de/dsp/caps.html | GPL-3.0-or-later | 0.9.26 2018-10-18 | to write | none |
| caps-lv2 | MOD's LV2 port of CAPS | https://github.com/mod-audio/caps-lv2 | GPL-3.0 | no releases — snapshot only (2020-05) | snapshot-only: needs opt-in | none |
| cmt | Computer Music Toolkit: delays, filters, freeverb, dynamics, LADSPA | https://www.ladspa.org/cmt/ | GPL-2.0-or-later | 1.18 2021-09-10 | to write | none |
| tap-plugins | TAP: reverb, EQ, dynamics, de-esser, echo, tube warmth, LADSPA | https://tomscii.sig7.se/tap-plugins/ | GPL-2.0-or-later | 1.0.0 2017-11-16 (only as Debian's orig tarball; upstream repository deleted) | decision: Debian tarball as the source | none |
| tap-lv2 | MOD's LV2 port of TAP | https://github.com/mod-audio/tap-lv2 | GPL-2.0 | no releases — snapshot only (2018-02) | snapshot-only: needs opt-in | none |
| invada-studio-plugins-lv2 | Invada compressor, EQ, reverb, tube, delay, LV2 | https://launchpad.net/invada-studio | GPL-2.0 | 1.2 2009-08-23 (pre-LV2-1.0); falkTX fork has no releases (2021-08) | snapshot-only: needs opt-in (the fork) | none |
| distrho-ports | JUCE ports: Arctican Function/Pilgrim, drowaudio, EasySSP, eqinox, HiReSam, JuceOPL, KlangFalter, LUFS Meter, Luftikus, PitchedDelay, ReFine, StereoSourceSeparation, TAL Dub-3/Filter-2/Reverb 2-3/Vocoder-2, Temper, Vex, Wolpertinger; LV2/VST2/VST3 | https://github.com/DISTRHO/DISTRHO-Ports | GPL-2.0-or-later / GPL-3.0 per port | 2021-03-15 | to write (build without dexed, tal-noisemaker, vitalium, obxd, packaged separately; ports added after 2021 are snapshot-only) | none |
| dpf-plugins | DPF-Plugins: 3BandEQ, 3BandSplitter, AmplitudeImposer, CycleShifter, Kars, MVerb, Nekobi, PingPongPan, SoulForce, MaBitcrush, MaFreeverb, MaGigaverb, MaPitchshift, glBars, ProM | https://github.com/DISTRHO/DPF-Plugins | ISC, GPL-2.0-or-later, GPL-3.0, LGPL-3.0 per plugin | v1.7 2023-04-15 | to write (ProM uses projectm, in tree) | none |
| artyfx | OpenAV ArtyFX: Bitta, Della, Filta, Kuiza, Masha, Panda, Roomy, Satma, Vihda, Whaaa, LV2 | https://github.com/openAVproductions/openAV-ArtyFX | GPL-2.0-or-later | release-1.3.1 2021-01-15 | to write | none |
| infamousplugins | ssj71: envelope follower, Hip2B, Stuck, Power Up/Down, Ewham, Casynth, LV2 | https://github.com/ssj71/infamousPlugins | GPL-2.0 | v0.3.2 2023-05-05 | to write | ntk |
| socalabs-plugins | Socalabs slPlugins (~30): Compressor, Delay, Limiter, Gate, Expander, SimpleVerb, PitchTrack, BitCrusher, GraphicEQ, CrossFeed, meters, scopes, SFX8; VST3/LV2/CLAP | https://github.com/FigBug/slPlugins | BSD-3-Clause | per-plugin tags; newest sfx8_v1.2.0 2026-12-07 | decision: which tag counts as the release | none |
| uhhyou-plugins | Uhhyou Plugins: about 45 effects and synths (reverbs, delays, shapers, limiter, EQ, synths), VST3 | https://github.com/ryukau/VSTPlugins | GPL-3.0 | UhhyouPlugins0.71.0 2026-09-18 | to write | vst3sdk (if not a submodule) |
| wstd-plugins | Wasted Audio WSTD: EQ, 3Q, FLANGR, FL3NGR, DLAY, DL3Y, MANGLR, M3NGLR, CRSHR, FLDR, SMTHR (11 repos), LV2/VST3/CLAP | https://github.com/Wasted-Audio | GPL-3.0 | v1.1.1 2025-12-09 | to write | hvcc (if the generated code is not committed) |
| shiro-plugins | SHIRO: Harmless, Larynx, Modulay, Shiroverb, Pitchotto, Stutterpitch, LV2 | https://github.com/ninodewit/SHIRO-Plugins | GPL-3.0 | no releases — snapshot only (2020-11) | snapshot-only: needs opt-in | none |
| mod-max-gen-plugins | MOD's Max gen~ effects, LV2 | https://github.com/mod-audio/max-gen-plugins | ISC | no releases — snapshot only (2026-12) | snapshot-only: needs opt-in | none |
| mod-hvcc-plugins | MOD's Pure Data effects, LV2 | https://github.com/mod-audio/hvcc-plugins | ISC | no releases — snapshot only (2026-12) | snapshot-only: needs opt-in | hvcc (if not pre-generated) |
| remaincalm-dpfports | remaincalm effects on DPF, LV2 | https://github.com/remaincalm/dpfports | LGPL-3.0 | no releases — snapshot only (2021-02) | snapshot-only: needs opt-in | none |
| plujain-plugins | Houston4444 MOD-oriented effects, LV2 | https://github.com/Houston4444/plujain-plugins | GPL-2.0 | no releases — snapshot only (2018-07) | snapshot-only: needs opt-in | none |
| nih-plug-plugins | robbert-vdh: Spectral Compressor, Diopser, Crisp, Puberty Simulator, Safety Limiter, Buffr Glitch, Soft Vacuum, Loudness War Winner; VST3/CLAP (Rust) | https://github.com/robbert-vdh/nih-plug | GPL-3.0-or-later (framework ISC) | spectral-compressor-0.4.3 2023-03-31, buffr-glitch-0.2.0 2023-01-17; the rest untagged | written (the two tagged; the rest as snapshots of master de42101, opted in) | none |
| dsp | bmc0 dsp: CLI effects processor with a LADSPA frontend | https://github.com/bmc0/dsp | ISC | v2.0 2025-04-15 | to write | none |

### Dynamics (compressors, limiters, gates, loudness)

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| master_me | automatic mastering for streams and podcasts, LV2/VST3/CLAP/LADSPA/JACK | https://github.com/trummerschlunk/master_me | GPL-3.0-or-later | 1.3.1 2025-07-02 | to write | none |
| zl-compressor | ZL Compressor | https://github.com/ZL-Audio/ZLCompressor | AGPL-3.0 | 0.6.1 2026-09-28 | to write | none |
| zl-limiter | ZL Limiter | https://github.com/ZL-Audio/ZLLimiter | AGPL-3.0 | 0.1.1 2026-12-30 | to write (very new) | none |
| valentine | Tote Bag Labs pumping compressor and saturator, VST3 and standalone (no LV2 upstream) | https://github.com/tote-bag-labs/valentine | GPL-3.0 | v1.2.0 2026-12-31 | written (2027-01-02) | none |
| squeezer | mzuther Squeezer compressor, with K-Meter and traKmeter | https://github.com/mzuther/Squeezer | GPL-3.0 | v2.5.4 2020-04-17 | to write; unmaintained | premake |
| lamb | lamb-rs lookahead compressor/limiter (Faust in nih-plug), VST3/CLAP | https://github.com/magnetophon/lamb-rs | AGPL-3.0 | v2.1.0 2024-09-18 | to write | faust (likely) |
| bshapr | sjaehn beat/envelope shaper, LV2 | https://github.com/sjaehn/BShapr | GPL-3.0-only | v0.13 2021-06-06 | to write | none |
| zita-dpl1 | Fons look-ahead peak limiter, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.3.3 2018-08-25 | to write | clthreads, clxclient |
| zita-dc1 | Fons compressor, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.3.3 2019-03-23 | to write | clthreads, clxclient |
| sound-gambit | x42 peak limiter for audio files (CLI) | https://github.com/x42/sound-gambit | GPL-3.0-or-later | v0.7 2022-03-20 | to write | none |
| ebumeter | Fons EBU R128 loudness meter, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ebumeter-doc/quickguide.html | GPL-2.0-or-later | 0.5.1 | to write | clthreads, clxclient |

### EQ and filters

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| eq10q | EQ10Q: 1/4/6/10-band EQ, compressor, gate, bass-up, M/S, LV2 | https://github.com/sapista/eq10q | GPL-3.0 | 2.3 (tag named "eq10q") 2026-09-26 | to write | gtkmm2.4 |
| zl-equalizer | ZL dynamic EQ | https://github.com/ZL-Audio/ZLEqualizer | AGPL-3.0 | 1.4.2 2026-11-09 | to write | none |
| zl-spectrum-equalizer | ZL dynamic spectrum EQ | https://github.com/ZL-Audio/ZLSpectrumEqualizer | AGPL-3.0 | 0.1.2 2026-11-09 | to write (very new) | none |
| chow-multitool | ChowMultiTool: EQ, filters, band split, waveshaper, generator | https://github.com/Chowdhury-DSP/ChowMultiTool | GPL-3.0 | v1.1.0 2024-02-13 | to write | none |
| fil-plugins | Fons 4-band parametric EQ, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.3.0 2009-06-09 | to write | none |
| zita-eq1 | Fons parametric EQ, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/downloads/ | GPL-3.0-or-later (unverified) | 0.3.4 2025-04-25 | to write | clthreads, clxclient |
| fomp | drobilla's LV2 port of Fons' MCP, VCO, FIL and WAH plugins | https://gitlab.com/drobilla/fomp | GPL-2.0-or-later | 1.2.4 2022-08-13 | to write | none |
| blow | sjaehn low-end enhancer, LV2 | https://github.com/sjaehn/BLow | GPL-3.0 | 1.2.0 2022-03-31 | to write | none |
| filtr | tiagolr FILT-R envelope filter | https://github.com/tiagolr/filtr | AGPL-3.0 | v1.3.0 2026-07-06 | to write | none |

### Reverb and convolution

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| rev-plugins | Fons zita-rev1 reverb, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-3.0-or-later | 0.8.1 2022-06-28 | to write | none |
| g2reverb | Fons stereo reverb, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.7.1 2014-03-09 | to write | none |
| zita-rev1 | Fons reverb, JACK app | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.2.2 2018-08-25 | to write | clthreads, clxclient |
| jconvolver | Fons real-time convolution engine, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-2.0 | 1.1.0 2021-07-09 | to write | none |
| ir-lv2 | IR convolution reverb, LV2 | https://tomszilagyi.github.io/plugins/ir.lv2/ | GPL-2.0-or-later | 1.3.4 (only Debian's orig tarball; upstream deleted) | decision: Debian tarball as the source | none |
| cloudreverb | Linux port of Cloud Seed algorithmic reverb, LV2/VST3 | https://github.com/xunil-cloud/CloudReverb | GPL-3.0 | v0.5 2026-04-14 | to write | none |
| aether | Cloud Seed-based reverb, LV2 | https://github.com/Dougal-s/Aether | MIT | v1.2.1 2021-08-14 | to write; unmaintained since 2023 | none |
| roomreverb | ElephantDSP Room Reverb, LV2/VST3/CLAP | https://github.com/cvde/RoomReverb | GPL-3.0 | v1.4.1 2025-09-15 | to write | none |
| sg-323 | Ursa Major Stargate 323 reverb emulation, LV2/VST3/CLAP | https://github.com/greyboxaudio/SG-323 | GPL-3.0 | 1.3.0 2026-12-08 | to write | none |
| reevr | tiagolr REEV-R convolution reverb with modulation | https://github.com/tiagolr/reevr | GPL-3.0 | v1.4.0 2026-01-22 | to write | none |
| fogpad | igorski reverb with freeze, VST3 | https://github.com/igorski/fogpad | MIT | 1.0.3 2025-05-15 | to write | vst3sdk |
| cloudseed | original Cloud Seed | https://github.com/ValdemarOrn/CloudSeed | MIT | v1.0.1 2018-04-25 | not packageable: Windows-only (C#/.NET); cloudreverb is the Linux port | — |

### Delay

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| chow-matrix | ChowMatrix tree delay, LV2/VST3 | https://github.com/Chowdhury-DSP/ChowMatrix | BSD-3-Clause | v1.3.0 2021-12-21 | to write; unmaintained | none |
| qdelay | tiagolr dual delay | https://github.com/tiagolr/qdelay | GPL-3.0 | v1.2.3 2026-09-16 | to write | none |
| sirial | tiagolr rhythmic delay | https://github.com/tiagolr/sirial | GPL-3.0 | v1.1.1 2026-03-22 | to write | none |
| time12 | tiagolr TIME-12 envelope-driven delay | https://github.com/tiagolr/time12 | GPL-3.0 | v1.2.3 2026-01-11 | to write | none |
| regrader | igorski degrading delay, VST3 | https://github.com/igorski/regrader | MIT | 1.0.5 2025-05-08 | to write | vst3sdk |
| cocoa-delay | Cocoa Delay | https://github.com/tesselode/cocoa-delay | MIT | v1.0 2018-09-01 | not packageable: Windows/Xcode projects only | — |

### Modulation and glitch

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| chow-phaser | ChowPhaser, VST3 only (JUCE 6.0.7 has no LV2) | https://github.com/jatinchowdhury18/ChowPhaser | BSD-3-Clause | v1.1.1 2021-04-23 | written (2027-01-02); unmaintained | none |
| mcp-plugins | Fons Moog filters, phasers, chorus, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.4.0 2009-04-26 | to write | none |
| wah-plugins | Fons wah, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.1.0 2014-03-09 | to write | none |
| stone-phaser | analogue phaser (Faust), LV2/VST2 | https://github.com/jpcima/stone-phaser | BSL-1.0 | v0.1.2 2019-09-28 | to write; unmaintained | none |
| bvibratr | sjaehn vibrato, LV2 | https://github.com/sjaehn/BVibratr | GPL-3.0 | v1.2.0 2026-03-03 | to write | none |
| bchoppr | sjaehn audio stream chopper, LV2 | https://github.com/sjaehn/BChoppr | GPL-3.0-or-later | 1.12.8 2026-03-14 | to write | none |
| bslizr | sjaehn sequenced slicer, LV2 | https://github.com/sjaehn/BSlizr | GPL-3.0-only | 1.2.16 2021-06-06 | to write | none |
| bjumblr | sjaehn pattern re-sequencer, LV2 | https://github.com/sjaehn/BJumblr | GPL-3.0 | 1.6.8 2021-09-10 | to write | none |
| boops | sjaehn B.Oops glitch sequencer, LV2 | https://github.com/sjaehn/BOops | GPL-3.0 | 1.8.2 2021-09-03 | to write | none |
| bspacr | sjaehn space effect, LV2 | https://github.com/sjaehn/BSpacr | GPL-3.0 | 1.2.0 2021-03-31 | to write | none |
| gate12 | tiagolr trance gate / volume shaper | https://github.com/tiagolr/gate12 | GPL-3.0 | v1.3.3 2026-01-21 | to write | none |
| plujain-ramp | tempo-synced volume ramp, LV2 | https://github.com/Houston4444/plujain-ramp | GPL-2.0 | v1.1.3 2019-07-15 | to write | none |
| bitrot | glitch effects, LV2/LADSPA | https://github.com/grejppi/bitrot | Apache-2.0 | no releases — snapshot only (2023-07) | snapshot-only: needs opt-in; unmaintained | none |

### Distortion and saturation

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| chow-tape-model | ChowTapeModel analogue tape, LV2/VST3/CLAP/standalone | https://github.com/jatinchowdhury18/AnalogTapeModel | GPL-3.0 | v2.11.4 2023-11-05 | to write | none |
| chow-centaur | ChowCentaur Klon pedal (RNN + WDF), LV2/VST3 | https://github.com/jatinchowdhury18/KlonCentaur | BSD-3-Clause | v1.4.0 2021-05-26 | left out (2027-01-02, the maintainer): its toms917 (ACM TOMS Algorithm 917) code states no licence; ACM's pre-2013 terms may bar commercial use | none |
| wolf-shaper | waveshaper with a graph editor, LV2/VST3/DSSI/JACK | https://github.com/wolf-plugins/wolf-shaper | GPL-3.0-or-later | v1.0.2 2023-05-14 | to write | none |
| bangr | sjaehn dynamic distortion, LV2 | https://github.com/sjaehn/BAngr | GPL-3.0 | 1.6.4 2026-03-07 | to write | none |
| fire | multiband distortion, LV2/VST3/CLAP | https://github.com/jerryuhoo/Fire | AGPL-3.0 (artwork CC BY-NC-SA 4.0) | v2.1.1 2026-12-11 | written (2027-01-02); its artwork is CC BY-NC-SA 4.0, ships as upstream does, like Cardinal (2027-01-02, the maintainer) | none |
| mod-distortion | MOD DS1, BigMuff, Fuzz Face, Guvnor, Rat, LV2 | https://github.com/mod-audio/mod-distortion | GPL-3.0 | no releases — snapshot only (2019-10) | snapshot-only: needs opt-in | none |

### Utility, metering, spatial

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| wolf-spectrum | spectrogram, LV2/VST/JACK | https://github.com/wolf-plugins/wolf-spectrum | GPL-3.0 | v1.0.0 2019-04-15 | to write | none |
| spectacle | real-time spectrum analyser, LV2/VST2/standalone | https://github.com/jpcima/spectacle | ISC | v2.0 2021-05-12 | to write | none |
| zl-splitter | ZL L/R, M/S and band splitter | https://github.com/ZL-Audio/ZLSplitter | AGPL-3.0 | 0.4.0 2026-11-07 | to write | none |
| blop | bandlimited oscillators and filters, LADSPA | https://blop.sourceforge.net/ | GPL-2.0-or-later | 0.2.8 2004-06-15 | to write; unmaintained | none |
| blop-lv2 | drobilla's LV2 port of BLOP | https://gitlab.com/drobilla/blop-lv2 | GPL-3.0-only | 1.0.4 2022-08-13 | to write | none |
| vco-plugins | Fons anti-aliased oscillators, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.3.0 2009-04-26 | to write | none |
| amb-plugins | Fons Ambisonic panners and rotators, LADSPA | https://kokkinizita.linuxaudio.org/linuxaudio/ladspa/ | GPL-2.0-or-later | 0.8.1 2010-11-30 | to write | none |
| zita-mu1 | Fons stereo monitoring organiser, JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.3.3 2018-08-25 | to write | clthreads, clxclient |
| zita-bls1 | Fons Blumlein shuffler (binaural to speakers), JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.4.0 2024-10-04 | to write | clthreads, clxclient |
| zita-lrx | Fons crossover (CLI), JACK | https://kokkinizita.linuxaudio.org/linuxaudio/ | GPL-3.0-or-later | 0.1.2 2018-08-25 | to write | clthreads |
| mod-utilities | MOD gain, mixers, switchboxes, filters, crossovers, LV2 | https://github.com/mod-audio/mod-utilities | GPL-2.0 | no releases — snapshot only (2026-10) | snapshot-only: needs opt-in | none |
| mod-cv-plugins | MOD control-voltage tools (~22), LV2 | https://github.com/mod-audio/mod-cv-plugins | GPL-3.0-or-later per README, no licence file | no releases — snapshot only (2026-10) | snapshot-only: needs opt-in | none |
| mod-audio-mixer-lv2 | MOD 4-channel mixer, LV2 | https://github.com/mod-audio/mod-audio-mixer-lv2 | none | no releases | not packageable: no licence | — |
| iem-plugin-suite | IEM Ambisonics suite (~20: encoders, decoders, reverb, EQ, compressor), LV2/VST3/standalone | https://git.iem.at/audioplugins/IEMPluginSuite | GPL-3.0-or-later | v1.16.0 2026-09-30 | to write | none |
| ambix | ambiX Ambisonic encoder/decoder/rotator suite, LV2/VST3 | https://github.com/kronihias/ambix | GPL-2.0-or-later | v0.5.2 2026-12-19 | to write | none |
| sparta | SPARTA spatial audio suite (binauraliser, decoders, beamformers), LV2/VST3 | https://github.com/leomccormack/SPARTA | GPL-3.0 (SAF ISC + GPL modules) | v1.8.2 2026-01-25 | to write | lapacke (check whether openblas builds it) |
| tilr-jsfx, saike-jsfx | tiagolr and Joep Vanlier JSFX effects (need a JSFX host: ysfx) | https://github.com/tiagolr/tilr_jsfx, https://github.com/JoepVanlier/JSFX | MIT | tilr: no releases; Saike: tag v0.2.0 2024-09-22, no release object | snapshot-only: needs opt-in (tilr); to write after ysfx (Saike, the tag counts if the maintainer agrees) | ysfx |
| jsfx-geraintluff | Geraint Luff's JSFX | https://github.com/geraintluff/jsfx | custom, forbids public redistribution | — | not packageable: licence | — |
| reaper-js-effects | Cockos' stock JS effects | https://www.reaper.fm | proprietary | — | not packageable: ships only with REAPER | — |
| closed freeware | Voxengo, MeldaProduction, TDR, Xfer OTT, Valhalla Supermassive, Youlean, Full Bucket, ReaPlugs, Ripchord, dblue Glitch 2, Pitchproof | — | proprietary | — | not packageable: closed source | — |

## MIDI tools

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| x42-plugins (midifilter, stepseq, midimap) | MIDI filters, step sequencer | — | — | — | in tree | none |
| sherlock-lv2 | LV2 atom/MIDI/OSC inspector (named -lv2: the tree's `sherlock` is an unrelated OSINT tool) | https://git.open-music-kontrollers.ch/~hp/sherlock.lv2 | Artistic-2.0 | 0.28.0 2021-04-14 | to write | none |
| moony-lv2 | Lua-scripted MIDI/OSC/atom processors, LV2 | https://git.open-music-kontrollers.ch/~hp/moony.lv2 | Artistic-2.0 | 0.40.0 2021-07-15 | to write | none |
| midi-matrix-lv2 | MIDI channel matrix/filter, LV2 | https://git.open-music-kontrollers.ch/~hp/midi_matrix.lv2 | Artistic-2.0 | 0.30.0 2021-04-14 | to write | none |
| vm-lv2 | stack-based virtual machine for control/MIDI, LV2 | https://git.open-music-kontrollers.ch/~hp/vm.lv2 | Artistic-2.0 | 0.14.0 2021-04-14 | to write | none |
| eteroj-lv2 | OSC/MIDI input, output and conversion, LV2 | https://git.open-music-kontrollers.ch/~hp/eteroj.lv2 | Artistic-2.0 | 0.10.0 2021-04-14 | to write | none |
| mephisto-lv2 | write Faust DSP live inside an LV2 plugin | https://git.open-music-kontrollers.ch/~hp/mephisto.lv2 | Artistic-2.0 | 0.18.2 2022-04-15 | to write | faust, libvterm |
| jit-lv2, orbit-lv2 | OMK JIT experiment; timing/beat plugins | https://git.open-music-kontrollers.ch/~hp/ | Artistic-2.0 | no releases — snapshot only (2026-08) | snapshot-only: needs opt-in | none |
| midimsg-lv2 | MIDI-message translation plugins, LV2 | https://github.com/blablack/midimsg-lv2 | GPL-3.0 | v0.0.5 2019-02-23 | to write; archived | none |
| bsequencer | sjaehn multi-channel MIDI step sequencer, LV2 | https://github.com/sjaehn/BSEQuencer | GPL-3.0 | 1.8.10 2021-09-10 | to write | none |
| bschaffl | sjaehn MIDI swing/groove quantiser, LV2 | https://github.com/sjaehn/BSchaffl | GPL-3.0 | 1.4.10 2022-06-21 | to write | none |
| qmidiarp | MIDI arpeggiator, sequencer, LFO, LV2 + standalone | https://github.com/emuse/qmidiarp | GPL-2.0-or-later | 0.7.5 2026-08-11 | to write | none |
| stochas | probability step sequencer, VST3/CLAP + standalone | https://github.com/surge-synthesizer/stochas | GPL-3.0 | v1.4.0 2026-11-19 | to write (24 MB source asset with JUCE) | none |
| seq66 | live MIDI looper/sequencer (Seq24 successor), Qt | https://github.com/ahlstromcj/seq66 | GPL-2.0-or-later | 0.99.28 2026-10-09 | to write | none |
| helio | Helio music sequencer for MIDI composition | https://github.com/helio-fm/helio-sequencer | GPL-3.0 | 3.18 2026-09-11 (tag) | to write | none |
| midish | command-line MIDI sequencer and filter | https://midish.org | 0BSD (unverified) | 1.5.0 2026-08-30 | to write | none |
| mamba | virtual MIDI keyboard and live MIDI looper, JACK | https://github.com/brummer10/Mamba | 0BSD | v2.6 2024-03-23 | to write | libsmf |
| vmpk | Virtual MIDI Piano Keyboard | https://github.com/pedrolcl/vmpk | GPL-3.0-or-later | v0.9.3 2026-11-06 | to write | drumstick |
| qmidinet | MIDI over UDP multicast | https://github.com/rncbc/qmidinet | GPL-2.0-or-later | v1.0.2 2026-06-03 | to write | none |
| a2jmidid | ALSA-sequencer to JACK MIDI bridge | https://github.com/jackaudio/a2jmidid | GPL-2.0-or-later | 9 2019-09-23 | decision: probably not needed (PipeWire bridges ALSA MIDI) | none |

## Hosts and tools

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| ardour, carla, gjallar, lmms, qpwgraph, lilv, suil | — | — | — | — | in tree | none |
| qtractor | rncbc audio/MIDI multitrack sequencer; hosts LV2/VST3/CLAP | https://github.com/rncbc/qtractor | GPL-2.0-or-later | v1.7.2 2026-12-29 | to write | none |
| jalv | drobilla's minimal LV2 host (GTK3, Qt6, console) | https://gitlab.com/lv2/jalv | ISC | 1.10.0 2026-06-11 | to write | none |
| jalv-select | pick an LV2 plugin and run it in jalv | https://github.com/brummer10/jalv_select | Unlicense | v1.3 2019-06-08 | to write after jalv | jalv |
| luma | brummer10 light LV2/CLAP/VST3/JSFX/LADSPA host and patchbay | https://github.com/brummer10/Luma | BSD-3-Clause | v0.3.0 2026-12-28 | to write (new project) | none |
| element | Kushview modular plugin host (LV2/VST3/CLAP) | https://github.com/kushview/element | GPL-3.0-or-later | 1.2.0 2026-08-05 | to write (JUCE and sol2 via FetchContent, pinned) | none |
| ysfx | JSFX host library and VST3/CLAP plugin | https://github.com/JoepVanlier/ysfx | Apache-2.0 | v0.0.47 2026-08-19 (tag) | to write (Carla already carries its own ysfx copy) | none |
| plugdata | Pure Data as a plugin and app, LV2/VST3/CLAP | https://github.com/plugdata-team/plugdata | GPL-3.0 | v0.9.4 2026-12-20 | to write | none |
| mod-host | MOD's headless LV2 host | https://github.com/mod-audio/mod-host | GPL-3.0 | v1.15.0.3374 2026-11-15 (MOD OS build tags) | to write | none |
| lv2lint | LV2 plugin checker | https://git.open-music-kontrollers.ch/~hp/lv2lint | Artistic-2.0 | 0.16.2 2022-04-15 | to write | none |
| lv2file | apply LV2 plugins to audio files (CLI) | https://github.com/jeremysalwen/lv2file | GPL-3.0 | 0.95 2022-02-21 | to write; unmaintained | argtable2 |
| plugin-torture | LV2/LADSPA plugin stress tester | https://github.com/cth103/plugin-torture | GPL-2.0 | tag v5 2016 | to write; unmaintained | none |
| xuidesigner | WYSIWYG LV2 GUI/plugin generator (developer tool) | https://github.com/brummer10/XUiDesigner | 0BSD | v1.1 2024-10-10 | to write | none |
| patchmatrix | JACK patchbay drawn as a matrix | https://git.open-music-kontrollers.ch/~hp/patchmatrix | Artistic-2.0 | 0.26.0 2021-07-15 | to write | none |
| patchage | JACK/ALSA patchbay | https://gitlab.com/drobilla/patchage | GPL-3.0-or-later | 1.0.10 2022-09-10 | to write | ganv, gtkmm2.4 |
| ingen | drobilla's modular LV2 host | https://gitlab.com/drobilla/ingen | AGPL-3.0-or-later | no releases — snapshot only (2026-04) | snapshot-only: needs opt-in | ganv, raul, gtkmm2.4 |
| new-session-manager | NSM session manager (nsmd, jackpatch, GUI) | https://github.com/jackaudio/new-session-manager | GPL-3.0-or-later | v1.6.1 2022-10-12 | to write | none |
| raysession | NSM-compatible session manager with patchbay | https://github.com/Houston4444/RaySession | GPL-2.0-or-later | v0.18.0 2026-04-11 | to write | none |
| patchance | JACK patchbay (RaySession's canvas) | https://github.com/Houston4444/Patchance | GPL-2.0-or-later | v1.4.0 2026-04-11 | to write | none |
| jack-mixer | multi-channel JACK mixer | https://github.com/jack-mixer/jack_mixer | GPL-2.0-only | release-19 2024-07-13 | to write | none |
| jack-example-tools | jack_lsp, jack_connect and the other JACK tools | https://github.com/jackaudio/jack-example-tools | GPL-2.0-or-later | 4 2023-02-02 | to write | none |
| jacktrip | low-latency audio over the network (rehearse remotely) | https://github.com/jacktrip/jacktrip | GPL-3.0 AND LGPL-3.0 AND MIT | v3.0.1 2026-08-30 | to write | none |
| qjackctl | JACK control and patchbay | https://github.com/rncbc/qjackctl | GPL-2.0-or-later | v1.0.6 2026-04-30 | decision: little use with PipeWire and qpwgraph | none |
| muse | MusE audio/MIDI DAW | https://github.com/muse-sequencer/muse | GPL-2.0-or-later | 5.0.0 2026-12-07 | to write | none (libinstpatch optional) |
| giada | loop machine and live sampler; hosts VST3/LV2 | https://github.com/monocasual/giada | GPL-3.0-or-later | 1.6.1 2026-12-21 | to write (21 MB source asset) | none |
| sooperlooper | live looping sampler | https://github.com/essej/sooperlooper | GPL-2.0-or-later | v1.7.9 2023-06-17 (tag) | to write | none |
| luppp | OpenAV live looper | https://github.com/openAVproductions/openAV-Luppp | GPL-3.0-or-later | release-1.2.1 2019-04-15 | to write; unmaintained | ntk |
| non-xt | Non-Mixer/Sequencer/Timeline continuation | https://github.com/Stazed/non | GPL-2.0 | non-mixer-v1.3.0 2021-01-28 | to write; unmaintained | ntk |
| yabridge | run Windows VST2/VST3/CLAP plugins through Wine | https://github.com/robbert-vdh/yabridge | GPL-3.0-or-later | 5.1.1 2024-11-04 | to write (meson wraps pinned) | none |
| cadence / catia | KXStudio tools | https://github.com/falkTX/Cadence | GPL-2.0 | v0.9.2 2022-06-18 | not packageable: archived, replaced by Carla, RaySession, qpwgraph | — |

## App add-ons

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| **Audacity** | | | | | | |
| audacity3-openvino | Intel's AI module for Audacity 3: music separation, Whisper transcription, noise suppression, super resolution, MusicGen | https://github.com/intel/openvino-plugins-ai-audacity | GPL-3.0-only | v3.7.1-R4.2 2024-12-20 | in progress: a subpackage of audacity3 (3.7.9), off until enabled in Preferences > Modules; models as audacity3-openvino-models-{demucs,deepfilternet,noise-suppression,whisper-base,whisper-small,whisper-small-tdrz,super-resolution}. Not packaged: MusicGen (weights CC-BY-NC-4.0), the AudioSR "speech" model (no licence upstream: decision), whisper medium/large (not asked for). No Audacity 4 port | openvino, opencl-clhpp (written); pytorch; whisper.cpp 1.9.6 with OpenVINO built inside audacity3 (the whisper.cpp package stays without it) |
| audacity-nyquist-plugins | extra Nyquist effects, generators, analysers | https://plugins.audacityteam.org/nyquist-plugins | GPL-2.0-only (mostly) | unversioned single files | snapshot-only: needs opt-in | none |
| **MuseScore** | | | | | | |
| (bundled extensions) | colour notes, courtesy accidentals, note names, tuning, intervals, lyrics export, retrograde | https://github.com/musescore/MuseScore | GPL-3.0 | 4.7.8 | in tree (part of musescore) | none |
| musescore-plugin-xen-tuner | microtonal/xenharmonic tuning | https://github.com/euwbah/musescore-xen-tuner | GPL-3.0 | v0.4.0 2025-06-04 | not written: a MuseScore 3.6 plugin; upstream cannot get it to work on MuseScore 4 (issue #3 open) | none |
| musescore-plugin-fretboard | fretboard note input | https://github.com/dmitrio95/fretboard-plugin | MIT | v0.6.1 2026-07-09 | written (2027-01-02) | none |
| musescore-plugin-fingering-diagram | woodwind/brass fingering diagrams | https://github.com/eduardomourar/fingering-diagram | GPL-3.0 | v1.8.0 2026-12-11 | written (2027-01-02), with fonts-fiati 0.4.1 | none |
| musescore-plugin-tin-whistle | tin-whistle tablature | https://github.com/jgadsden/tin-whistle-tablature | GPL-2.0 | v4.2 2024-04-22 | written (2027-01-02): QtQuick.Dialogs 1.3 import removed for Qt 6; its Tin Whistle Tab font is not free (no sale, no changes), so the user downloads it | none |
| musescore-plugin-saxophone-fingerings | saxophone fingerings | https://github.com/ecstrema/saxophone-fingerings | MIT | tag "MS4" 2023-10-30 | not written: upstream says it does not work in MuseScore 4 (MuseScore issue #19252) | none |
| musescore-plugin-tempo-changes | gradual tempo changes | https://github.com/jeetee/MuseScore_TempoChanges | BSD-3-Clause | 3.4.1 2022-01-20 (MuseScore 4 support came later) | snapshot-only: needs opt-in | none |
| musescore-plugins (XiaoMigros tools, integer notation) | assorted | https://github.com/XiaoMigros | GPL-3.0 | no releases | snapshot-only: needs opt-in | none |
| harmonica tablature, shape notes, duration editor | popular MuseScore plugins | github.com/musescore, github.com/lgvr123 | no licence | — | not packageable: no licence | — |
| muse-sounds | MuseScore's orchestral library | musescore.com | proprietary | — | not packageable: closed | — |
| **Praat** | | | | | | |
| python-praat-parselmouth | Praat in Python | — | GPL-3.0-or-later | — | in tree | none |
| praat-vocal-toolkit | Praat plugin: voice effects, pitch and formant change, syllable nuclei, voice reports | https://www.praatvocaltoolkit.com/ | no licence file: "free and can be used for any purpose" | one unversioned zip (files dated 2026-02-18, 2.9 MB) | decision: unversioned, informal licence | none |
| sppas | SPPAS automatic annotation: alignment, syllables, Momel/INTSINT intonation | https://sppas.org/ | GPL-3.0-or-later | 5.2 2026-12-17 (91.5 MB) | to write (Python; wxPython GUI) | julius (for alignment) |
| voicelab | voice-analysis GUI built on parselmouth | https://github.com/Voice-Lab/VoiceLab | MIT | v2.0.0 2023-06-15 | written (2027-01-02): pins relaxed (the maintainer), three numpy 2 fixes | python-seaborn, python-qdarkstyle (both written) |
| prosodypro | Yi Xu's prosody-analysis script | https://www.homepages.ucl.ac.uk/~uclyyix/ProsodyPro/ | all rights reserved | 5.8.0 2026-10-14 | not packageable: no licence | — |
| praat-momel-intsint, easyalign | intonation and alignment plugins | no official download found | unknown | — | not packageable: no source or licence found (Momel/INTSINT is in SPPAS) | — |
| voicesauce | UCLA voice-quality analysis | https://phonetics.ucla.edu/voicesauce | — | — | not packageable: MATLAB | — |
| **Hydrogen** | | | | | | |
| hydrogen-drumkits-extra | free-licensed Hydrogen kits: Black Pearl 1.0, Gimme A Hand, BeatBuddy, VariBreaks (GPL), SF3007 (WTFPL), BJA_Pacific (CC-BY-SA-3.0), DeathMetal and the drummer-name kits (CC-BY), Audiophob (CC0), belofilms, rumpf (CC-BY-3.0), Denon CRB-90 (CC-BY-SA) | https://sourceforge.net/projects/hydrogen/files/Sound%20Libraries/ | mixed GPL-2.0 / CC0 / CC-BY / CC-BY-SA / WTFPL | files 2008–2023 | to write (~75 MB) | none |
| hydrogen-songs-patterns | Hydrogen songs and patterns | https://github.com/hydrogen-music/Song-and-pattern-repository | per file, no repository licence | no releases — snapshot only (2026-05) | snapshot-only: needs opt-in | none |
| **Guitarix**: see Amp and guitar (gxplugins-lv2, guitarml-tonelibrary). | | | | | | |

## Content: soundfonts, SFZ libraries, drum kits, presets

MuseScore 4.7 plays SF2/SF3 only (its synth is FluidSynth; Zerberus, the old SFZ player, is gone). The SFZ
libraries are for sfizz, liquidsfz, drumlabooh, Carla and Ardour. Sizes are download sizes.

| Package | What it is | Upstream | Licence | Latest release | Status | Missing deps |
|---|---|---|---|---|---|---|
| soundfont-fluid, -generaluser-gs, -musescore-general, -salamander-grand-piano, -upright-piano-kw | GM and piano soundfonts | — | — | — | in tree | none |
| vitalium-presets-* | Vitalium preset packs | — | — | — | in progress | — |
| drumgizmo-kit-crocellkit, -drskit | DrumGizmo kits | https://drumgizmo.org | CC-BY-4.0 | 1.1 / 2.1 | in progress (5.6 GB / 2.8 GB) | — |
| drumgizmo-kit-muldjordkit, -aasimonster, -shittykit | the remaining DrumGizmo kits | https://drumgizmo.org/kits/ | CC-BY-4.0 | 3.0 / 2.1 / 1.2 | decision: 2.5 / 2.4 / 0.37 GB (drumgizmo's NOTES.md records them as not packaged yet by choice) | none |
| soundfont-freepats-gm | FreePats General MIDI bank, SF2 + SFZ (not every GM instrument) | https://freepats.zenvoid.org/SoundSets/general-midi.html | GPL-3.0-or-later with the FreePats exception | 2022-10-26 | to write (238 MB 7z) | none |
| freepats-gm-percussion | FreePats GM drum set as Hydrogen kit, SFZ and SF2 | https://freepats.zenvoid.org/ | GPL-3.0-or-later with exception | 2020-08-22 | to write (~20 MB) | none |
| freepats-instruments | ~45 single-instrument FreePats sets (guitars, basses, timpani, bells, accordion, pianos) | https://github.com/freepats | CC0-1.0 (colomboADK GPL-2.0) | per repository (not checked one by one) | to write | none |
| freepats-muldjordkit | MuldjordKit as Hydrogen kit, SFZ and SF2 | https://github.com/freepats/muldjordkit | CC-BY-4.0 | 2020-10-18 | to write | none |
| sfz-upright-piano-kw | Upright Piano KW, SFZ + FLAC | https://freepats.zenvoid.org/Piano/ | CC0-1.0 | 20220221 | to write (33 MB) | none |
| sfz-salamander-grand-piano | Salamander Grand, SFZ + FLAC | https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html | CC-BY-3.0 | V3+20200602 | to write (742 MB) | none |
| sfz-salamander-drumkit | Salamander drum kit, SFZ | http://download.linuxaudio.org/musical-instrument-libraries/sfz/ | CC-BY-SA-3.0 | v1 2012-09-21 | to write (343 MB) | none |
| sfz-osiris-piano | Osiris Piano, SFZ | https://github.com/sfzinstruments/Osiris_Piano | CC0-1.0 | v0.925 2026-07-04 | to write (459 MB) | none |
| sfz-virtuosity-drums | Virtuosity multi-mic drum kit, SFZ | https://github.com/sfzinstruments/virtuosity_drums | CC0-1.0 | v0.925 2026-04-21 | to write (1.23 GB) | none |
| sfz-vsco2-ce | Versilian VSCO-2 Community Edition orchestra, SFZ (the 1.1.0 tag has no SF2) | https://github.com/sgossner/VSCO-2-CE | CC0-1.0 | 1.1.0 2019-01-17 | to write (~2.3 GB) | none |
| sfz-karoryfer | Karoryfer libraries (~27: basses, guitars, drums, sax, tuba, cello, piano) | https://github.com/sfzinstruments (karoryfer.*) | CC0-1.0 | per library, 2021-12 to 2025-06 | decision: 8.7 GB for all; one package per library | none |
| sfz-vcsl | Versilian Community Sample Library, SFZ | https://github.com/sgossner/VCSL | CC0-1.0 | only v1.2.2-RC 2019-01-03 | snapshot-only: needs opt-in (pre-release; ~4 GB) | none |
| sfz-splendid-grand-piano | public-domain Akai grand, SFZ | https://github.com/sfzinstruments/SplendidGrandPiano | public domain | no releases — snapshot only (2024-07) | snapshot-only: needs opt-in (73 MB) | none |
| sfz-naked-drums, sfz-headroom-piano, sfz-muldjordkit, sfz-drskit | WilkinsonAudio kits and SFZ ports of DrumGizmo kits | https://github.com/sfzinstruments | CC-BY-4.0 | no releases — snapshot only (2021–2022) | snapshot-only: needs opt-in (0.1–1.2 GB each) | none |
| sfz-discord-gm-bank | community SFZ General MIDI bank | https://github.com/sfzinstruments/Discord-SFZ-GM-Bank | CC0 / CC-BY per instrument | no releases — snapshot only (2024-08) | snapshot-only: needs opt-in (~180 MB) | none |
| sfz-sso | Sonatina Symphonic Orchestra, SFZ remake | https://github.com/peastman/sso | CC Sampling Plus 1.0 | v4.0 2024-12-24 | decision: Sampling+ is not a free licence (~1.3 GB) | none |
| virtual-playing-orchestra | VPO 3.3 SFZ orchestra | http://virtualplaying.com | mixed, includes Sampling+ and "no selling" parts | 3.3 | not packageable: non-free parts | — |
| soundfont-timbres-of-heaven | GM/GS SF2 | midkar.com | no redistribution without written permission | 3.4 | not packageable: no redistribution | — |
| soundfont-arachno | GM/GS SF2 | https://www.arachnosoft.com | no redistribution grant | 1.0 | not packageable: no grant | — |
| soundfont-sgm | SGM-V2.01 GM SF2 | mirrors only | unclear (samples of commercial origin) | 2.01 | not packageable: licence unclear | — |
| pianobook, chorium, musical-artifacts uploads | sample libraries and soundfonts | pianobook.co.uk, musical-artifacts.com | per item, mostly no redistribution grant | — | not packageable as a set (single items with a free licence could be added one by one) | — |

## Libraries and tools that the candidates need

Packages to write first (or decide on) because candidates above depend on them.

| Package | Needed by | Upstream | Licence | Latest release | Status |
|---|---|---|---|---|---|
| clthreads | every zita-* app, ebumeter, aeolus | https://kokkinizita.linuxaudio.org/linuxaudio/downloads/ | GPL-3.0-or-later (unverified) | 2.4.4 2026-11-21 | to write |
| clxclient | zita-* GUIs, ebumeter, aeolus | https://kokkinizita.linuxaudio.org/linuxaudio/downloads/ | GPL-3.0-or-later (unverified) | 3.9.2 2018-08-25 | to write |
| zita-alsa-pcmi | aeolus | https://kokkinizita.linuxaudio.org/linuxaudio/downloads/ | GPL-3.0-or-later (unverified) | not checked | to write |
| libspecbleach | noise-repellent | see Voice | LGPL-2.1 | v0.5.0 2026-12-13 | to write |
| libxtract | vamp-plugin-libxtract | see Analysis | Zlib | v1.6.0 2026-11-16 | to write |
| mxml (Mini-XML) | zynaddsubfx, yoshimi | https://github.com/michaelrsweet/mxml | Apache-2.0 (unverified) | releases exist, version not checked | to write |
| libinstpatch | swami, MusE (optional) | see Samplers | LGPL-2.1-only | v1.1.8 2026-10-18 | to write |
| faust | kpp, mephisto-lv2, lamb | https://github.com/grame-cncm/faust | GPL-2.0-or-later with exceptions (unverified) | releases exist, version not checked | to write (libfaust with LLVM for mephisto) |
| ntk | sorcer, fabla, infamousplugins, luppp, non-xt | https://github.com/linuxaudio/ntk (FLTK fork) | LGPL-2.0-or-later (unverified) | v1.3.1001 2021 (a tag) | written (2027-01-02) |
| gtkmm2.4 (gtkmm 2.24) | eq10q, vocproc, patchage, ingen | https://gitlab.gnome.org/GNOME/gtkmm | LGPL-2.1-or-later | 2.24.x (old series; not checked) | to write (glibmm2.4, cairomm1.0, pangomm1.4 are in the tree) |
| lv2-c++-tools | vocproc | Debian only (upstream gone) | GPL-3.0 (unverified) | 1.0.5 (not checked) | decision: dead library for one plugin |
| ganv, raul | patchage, ingen | https://gitlab.com/drobilla/ganv, .../raul | GPL-3.0 (unverified) | not checked | to write with patchage |
| drumstick | vmpk | https://sourceforge.net/projects/drumstick/ | GPL-3.0-or-later (unverified) | not checked | to write |
| libsmf | mamba | https://github.com/stump/libsmf | BSD-2-Clause (unverified) | not checked | to write |
| argtable2 | lv2file | https://argtable.sourceforge.io | LGPL-2.0-or-later (unverified) | 2-13 (not checked) | to write |
| libvterm | mephisto-lv2 | https://www.leonerd.org.uk/code/libvterm/ | MIT | not checked | to write |
| libgnomecanvas | swami, petri-foo | GNOME (archived) | LGPL-2.0 | 2.30.3 (old) | decision: dead GTK2 library |
| armadillo | mod-pitchshifter | https://arma.sourceforge.net | Apache-2.0 | not checked | to write if mod-pitchshifter is opted in |
| liblscp | linuxsampler, qsampler | https://www.linuxsampler.org | GPL-2.0 | 1.0.1 2025-03-27 | only with linuxsampler |
| vst3sdk | fogpad, regrader, transformant, uhhyou-plugins (when not a submodule) | https://github.com/steinbergmedia/vst3sdk | MIT (since 3.8; check the pinned version) | not checked | source entry per recipe, not a package |
| hvcc | wstd-plugins, mod-hvcc-plugins (if generated code is not committed) | https://github.com/Wasted-Audio/hvcc | GPL-3.0 (unverified) | not checked | check first whether it is needed |
| premake | squeezer | https://premake.github.io | BSD-3-Clause | 5.0 betas only (not checked) | decision (pre-release) |
| julius | sppas forced alignment | https://github.com/julius-speech/julius | BSD-like (unverified) | 4.6 (not checked) | to write |
| openvino, libtorch (pytorch), opencl-clhpp | audacity3-openvino | https://github.com/openvinotoolkit/openvino | Apache-2.0 / BSD-3-Clause / MIT | 2026.5.1 | in progress: openvino 2026.5.1 and opencl-clhpp written, pytorch provides libtorch; openvino-genai and openvino-tokenizers not needed (only MusicGen and the unreleased R5 use them) |

## Proposed batches

In priority order: voice and singing first, then what is most used. Each batch shares a build system or its
dependencies. Recipes only; the maintainer builds.

1. **Voice: denoising and pitch correction (small C, Make)**: talentedhack, autotalent, libspecbleach,
   noise-repellent, lv2vocoder (if the Debian tarball is accepted). The plain-C ones need only lv2/ladspa-sdk/fftw.
2. **Voice: JUCE and Rust denoisers, vocoder, stretch**: noise-suppression-for-voice, deepfilternet (LADSPA for
   EasyEffects; vendored crates), socalabs-voc, paulxstretch. All CMake/JUCE except deepfilternet.
3. **Fons Adriaensen base and apps (Make)**: clthreads, clxclient, zita-at1 (autotune), zita-rev1, zita-dpl1,
   ebumeter.
4. **Vamp for singing and harmony (Make + pinned qm-dsp)**: vamp-plugin-qm, vamp-plugin-nnls-chroma,
   vamp-plugin-cepstral-pitchtracker, vamp-plugin-expressive-means, vamp-plugin-match, sonic-annotator.
5. **Tuners and brummer10 Make/libxputty**: stomptuner, xtuner, gxplugins-lv2, tonetwistplugs, impulseloader,
   fluida-lv2.
6. **rncbc Qt6/CMake**: samplv1, synthv1, drumkv1, padthv1, qmidiarp, qtractor.
7. **Classic LADSPA (Make)**: caps-plugins, cmt, swh-plugins, blop, pvoc (+ tap-plugins if the Debian tarball is
   accepted).
8. **Fons LADSPA and drobilla meson**: rev-plugins, mcp-plugins, fil-plugins, vco-plugins, amb-plugins,
   wah-plugins; then g2reverb, fomp, blop-lv2, swh-lv2, jconvolver.
9. **Neural amps**: ratatouille-lv2, neuralrack, aida-x, neural-amp-modeler-lv2, guitarml-tonelibrary, proteus.
10. **Vamp, second set**: vamp-plugin-silvet, vamp-plugin-constant-q, vamp-plugin-tipic,
    vamp-plugin-segmentino, vamp-plugin-azi; then vamp-plugin-bbc, vamp-plugin-tempogram, vamp-plugin-beatroot,
    vamp-plugin-onsetsds, vamp-plugin-lossy-encoding-detector.
11. **Synth core**: mxml, zynaddsubfx, yoshimi, amsynth, setbfree, avldrums-lv2.
12. **DPF (Make, source assets carry DPF)**: dpf-plugins, wolf-shaper, wolf-spectrum, master_me, ninjas2,
    spectacle.
13. **Sessions and small hosts (meson/Python)**: jalv, jalv-select, new-session-manager, raysession, patchance,
    jack-mixer.
14. **sjaehn B.* (Make, same layout)**: bchoppr, bshapr, bslizr, bjumblr, boops, bangr; then bvibratr, bspacr,
    blow, bsequencer, bschaffl.
15. **Samplers and editors**: liquidsfz, polyphone, libinstpatch, drumlabooh, drumlabooh-kits.
16. **Small free content**: soundfont-freepats-gm, freepats-gm-percussion, sfz-upright-piano-kw,
    hydrogen-drumkits-extra, freepats-muldjordkit.
17. **MuseScore plugins (QML, install only)**: musescore-plugin-xen-tuner, -fretboard, -fingering-diagram,
    -tin-whistle, -saxophone-fingerings.
18. **ChowDSP (CMake/JUCE fork, chowdsp_utils)**: chow-tape-model, byod, chow-centaur, chow-matrix, chow-phaser,
    chow-multitool (+ chow-kick).
19. **JUCE synths**: ob-xf, six-sines, ripplerx, jc303, ultramaster-kr106, adlplug.
20. **OpenMusicKontrollers (meson)**: sherlock-lv2, moony-lv2, midi-matrix-lv2, vm-lv2, eteroj-lv2, patchmatrix,
    lv2lint.
21. **JUCE hosts and sequencers**: element, ysfx, stochas, helio, giada, plugdata.
22. **DISTRHO-Ports and tiagolr (JUCE)**: distrho-ports; reevr, gate12, time12, filtr, qdelay, sirial.
23. **Reverbs and ZL (CMake/JUCE)**: cloudreverb, roomreverb, sg-323, aether, zl-equalizer, zl-compressor,
    zl-splitter.
24. **Large free content**: sfz-salamander-grand-piano, sfz-salamander-drumkit, sfz-osiris-piano,
    sfz-virtuosity-drums, sfz-vsco2-ce.
25. **DAWs and loopers**: muse, sooperlooper, seq66, midish, qmidinet, jacktrip, jack-example-tools.
26. **Organs and small synths**: zita-alsa-pcmi, aeolus, aeolus-stops, foo-yc20, gmsynth-lv2, xmonk-lv2.
27. **Misc effects**: rakarrack-plus, artyfx, sound-gambit, dsp, plujain-ramp, stone-phaser, valentine, fire,
    schrammel-ojd.
28. **Spatial**: iem-plugin-suite, ambix, sparta, partiels.
29. **Heavy analysis**: libxtract, vamp-plugin-libxtract, vamp-plugin-whisper, vamp-plugin-crepe,
    vamp-plugin-basic-pitch, sonic-lineup, marsyas.
30. **Faust and gtkmm2 stacks**: faust, kpp, mephisto-lv2 (+ libvterm), lamb; gtkmm2.4, eq10q, ganv, patchage.
31. **Rust/VST3-SDK plugins**: octasine, onetrick-plugins, nih-plug-plugins (two tagged), fogpad, regrader,
    transformant, uhhyou-plugins.
32. **Legacy DSSI/GTK2 synths (low priority; clang 16+ fixes expected)**: hexter, whysynth, xsynth-dssi,
    nekobee, phasex; then minicomputer, horgand, bristol, din, ams, tunefish, string-machine.
33. **Leftovers**: socalabs-plugins and socalabs-synths (after the tag decision), GuitarML smartguitaramp,
    smartguitarpedal, chameleon, ts-m1n3, princepedal, smartamppro, fatfrog-lv2, toneshifteq, melmatcheq-lv2,
    gxmatcheq-lv2, loopino, luma, xuidesigner, mod-host, lv2file (+ argtable2), plugin-torture, midimsg-lv2,
    mamba (+ libsmf), vmpk (+ drumstick), wstd-plugins, squeezer, firefly-synth, js80p, spectmorph, bespokesynth,
    noisetorch, drumrox, guitarix-vst, yabridge, swami (+ libgnomecanvas), sppas (+ julius), marsyas.

## Needs the maintainer's decision

Decided 2027-01-01: **all snapshot-only items are opted in** (each recipe says so in its source comment and
NOTES.md). **Audacity 3.7.9 ships beside Audacity 4** as `audacity3`: Audacity 4.0 hosts LV2, VST3 and Nyquist only,
so Vamp and LADSPA add-ons extend `org.audacityteam.Audacity3`. The Debian-orig-only items and the huge downloads are
opted in too. Socalabs: each plugin is pinned to
its own latest tag. Still open: the other licence questions below.

**Snapshot-only (no releases; opt-in needed)** — voice-relevant first: mod-pitchshifter (harmonizer; also "GPL"
with no version), mod-splice-shifter, speech-denoiser (superseded; skip), zita-lv2 (zita-at2 autotune LV2;
unversioned tarball replaced in place), praat-vocal-toolkit (unversioned zip), audacity-nyquist-plugins,
vamp-plugin-tuning-difference, vamp-plugin-simple-cepstrum, vamp-plugin-ua, vamp-plugin-fanchirp,
vamp-plugin-miredu, vamp-plugin-essentia (beta), zyn-fusion, monique, shortcircuit-xt, obxd, triceratops,
bharvestr, fabla2, drmr, petri-foo, caps-lv2, tap-lv2, invada-studio-plugins-lv2 (falkTX fork), shiro-plugins,
bitrot, remaincalm-dpfports, plujain-plugins, rkrlv2, tamgamp-lv2, mod-utilities, mod-distortion, mod-cv-plugins,
mod-max-gen-plugins, mod-hvcc-plugins, the untagged nih-plug plugins, tilr-jsfx, jit-lv2, orbit-lv2, ingen, ntk
(blocks sorcer, fabla, infamousplugins, luppp, non-xt), musescore-plugin-tempo-changes, XiaoMigros plugins,
hydrogen-songs-patterns, sfz-vcsl (RC), sfz-splendid-grand-piano, the sfzinstruments CC-BY kits,
sfz-discord-gm-bank, DISTRHO-Ports' post-2021 ports.

**Sources that survive only as Debian tarballs**: tap-plugins 1.0.0, ir-lv2 1.3.4 (dfsg repack, Debian carries
5 patches), lv2vocoder 1.

**Licence doubts or non-free terms**: linuxsampler (GPL-2.0 plus "no commercial use"; decides qsampler, gigedit,
liblscp), vcv-rack (CC-BY-NC graphics; Cardinal covers it), sfz-sso (CC Sampling Plus), praat-vocal-toolkit
("free for any purpose", no licence text), mod-pitchshifter ("GPL", no version), neuralrecord (no licence
declared), brummer10's ToneTwistPlugs/ImpulseLoader (licence only in SPDX headers), socalabs-plugins (which of
the per-plugin tags is the release), Saike JSFX (a tag without a release object), gearmulator (needs
non-redistributable firmware ROMs to do anything).

**Huge downloads**: sfz-karoryfer 8.7 GB, drumgizmo kits muldjordkit 2.5 GB, aasimonster 2.4 GB, sfz-vcsl ~4 GB,
sfz-vsco2-ce ~2.3 GB, vamp-plugin-whisper models ~1.3 GB, sfz-virtuosity-drums 1.23 GB, sfz-sso ~1.3 GB,
sfz-salamander-grand-piano 742 MB, drumlabooh-kits ~320 MB, gxplugins-lv2 source 63 MB.

**Other choices**: a2jmidid and qjackctl (little use with PipeWire), the AudioSR "speech" model for audacity3-openvino (its
upstream checkpoint states no licence), vocproc (needs gtkmm2.4 and lv2-c++-tools only for itself), the IRCAM
TensorFlow Lite plugins (crepe, basic-pitch: ~10 nested pinned sources each), and whether rubberband's recipe
should switch its plugin options from `auto` to `enabled`.
