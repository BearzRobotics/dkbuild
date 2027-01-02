# vocalscope

VocalScope: a GTK4/libadwaita workstation for monophonic singing. It tracks the pitch of a recording (pYIN or YIN
through librosa; CREPE optional), turns it into notes in an editable piano roll, exports MIDI/JSON/CSV/PNG, renders the
notes as piano through FluidSynth and plays voice and piano together on one timeline (GStreamer). It also has a
headless command line (`vocalscope analyze|transcribe|render-piano|benchmark`). For a singer: see how steady and
in tune a sung line is, note by note, and hear the written-out melody on a piano beside the recording.

## Why wip/

- **A git snapshot, not a release**: the repository has no tags or releases (pyproject.toml says 0.5.1). Pinned to
  the HEAD commit of main, 025220e4 (2026-11-09), version `0_git20261109`. It waits here for the maintainer to opt it in
  (AGENTS.md rule 6).
- **Blocked on librosa**: pitch tracking (pYIN/YIN) and onset detection are librosa's. librosa needs numba, and numba
  needs llvmlite, which builds only against one LLVM major version (llvmlite 0.48+: LLVM 22; the tree has LLVM 23). So
  python-librosa needs an `llvm22` (or a static LLVM built inside llvmlite's recipe) first; then python-llvmlite,
  python-numba, and librosa's other missing dependencies: python-soxr, python-audioread, python-pooch,
  python-standard-aifc, python-standard-sunau (removed from the standard library in Python 3.13). VocalScope pins
  `librosa>=0.11,<0.12` (PyPI's newest is 1.1.0). docs/audio-plugins.md notes the same block for voicelab.
- Written for it in packages/ (releases): python-soundfile, python-pretty-midi, python-pyfluidsynth, python-mir-eval.

## Decisions

- Install with pip from the snapshot (setuptools; `vocalscope` console script).
- Upstream has no desktop file: files/vocalscope.desktop runs `vocalscope gui`, named after the GTK application id
  (io.github.vocalscope.VocalScope, gui.py) so the window matches it. No icon upstream: the themed
  `audio-input-microphone`.
- Optional extras: `synthesis` (pyfluidsynth) and `benchmark` (mir_eval) are rundeps (small). `crepe` (torch,
  torchaudio, torchcrepe) is not: python-torchaudio and python-torchcrepe are not in the tree, and pytorch is a 6-hour
  build; `--estimator crepe` says what is missing when chosen.
- soundfont-fluid is a rundep: the piano renderer looks for /usr/share/soundfonts/FluidR3_GM.sf2 first
  (synthesis/soundfont.py), which that package installs, so rendering works without choosing a SoundFont.
- `vocalscope dataset` downloads the Vocadito corpus only when the user runs it; nothing else uses the network.
- Licences: GPL-3.0-only; LICENSES/mirdata-BSD-3-Clause.txt (code adapted from mirdata) and THIRD_PARTY_NOTICES.md are
  installed beside it. No SoundFont or data is bundled.

## Default audio

VocalScope opens recordings from files; it does not record, so there is no input device. Playback (transport.py) with
the default sink `auto` tries `pipewiresink` first and `pulsesink` second, with no target: the default PipeWire sink.
Nothing changed.

## History (newest first)

- 0_git20261109 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written as a snapshot in
  wip/. Not built.
- (2027-01-02, the maintainer: opt in both snapshots): opted in and moved from wip/ to packages/. Not built.
