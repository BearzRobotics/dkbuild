# audacity3-openvino-models-demucs

Demucs v4 (Hybrid Transformer Demucs, htdemucs), converted to OpenVINO IR by Intel with the STFT/iSTFT steps taken
out (the module does those in C++): the model of the module's "OpenVINO Music Separation" effect, which splits a
track into vocals, drums, bass and other (or instrumental + vocals).

- Source: Hugging Face Intel/demucs-openvino at commit 97fc578f (2024-03-05): `htdemucs_v4.xml` (1.9 MB) and
  `htdemucs_v4.bin` (101 MB). 103 MB in all.
- Why this commit: the module's release (v3.7.1-R4.2) reads `openvino-models/htdemucs_v4.xml`
  (OVMusicSeparation.cpp). The repository's later commits (2025-09, 2026-09) moved the model to
  `htdemucs_v4/htdemucs_fwd.*` (a re-export, a different file) and added the fine-tuned variants
  (htdemucs_v4_ht_{bass,drums,other,vocals}) and the 6-source model (htdemucs_v4_6s): only the unreleased `next`
  branch of the module can load those, so they are not packaged.
- Licence: MIT (the model card; Meta's Demucs, code and weights, is MIT too).

Where: /usr/lib/openvino-models, the directory Intel's module (audacity3-openvino) reads: `FileNames::BaseDir()`
+ "openvino-models", and on Linux BaseDir is the directory above Audacity's library directory (/usr/lib/audacity3
-> /usr/lib; cf. packages/a/audacity3/NOTES.md). The effect lists the model only when every file is there.
Pinned by the Hugging Face commit (`resolve/<commit>/<file>`, sha256 each): the repository has no releases; the
maintainer asked for the models pinned this way (2027-01-01), so the version is `0_git<date of the commit>`.
Data only (`!check`, `!strip`); it depends on audacity3-openvino, the module that uses it.

## History (newest first)

- 0_git20240305 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
