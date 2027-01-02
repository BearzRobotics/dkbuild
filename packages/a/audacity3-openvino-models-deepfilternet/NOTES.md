# audacity3-openvino-models-deepfilternet

DeepFilterNet 2 and DeepFilterNet 3 (Hendrik Schröter et al.), real-time speech enhancement, converted by Intel
from the project's ONNX models to OpenVINO IR: two of the three models of the module's "OpenVINO Noise
Suppression" effect (the third is in audacity3-openvino-models-noise-suppression). Each model is three networks:
`enc`, `erb_dec`, `df_dec` (.xml/.bin), in `openvino-models/deepfilternet2/` and `.../deepfilternet3/`, the
directories the module looks in (OVNoiseSuppression.cpp, `is_deepfilter_model_present`).

- Source: Hugging Face Intel/deepfilternet-openvino at commit 0615a1b1 (2025-06-04, "unpack zips": the same files
  the earlier commit had as deepfilternet2.zip and deepfilternet3.zip, unpacked). 19 MB in all.
- Licence: MIT (the model card). DeepFilterNet itself (code and the ONNX models, github.com/Rikorose/DeepFilterNet)
  is MIT OR Apache-2.0.

Where: /usr/lib/openvino-models, the directory Intel's module (audacity3-openvino) reads: `FileNames::BaseDir()`
+ "openvino-models", and on Linux BaseDir is the directory above Audacity's library directory (/usr/lib/audacity3
-> /usr/lib; cf. packages/a/audacity3/NOTES.md). The effect lists the model only when every file is there.
Pinned by the Hugging Face commit (`resolve/<commit>/<file>`, sha256 each): the repository has no releases; the
maintainer asked for the models pinned this way (2027-01-01), so the version is `0_git<date of the commit>`.
Data only (`!check`, `!strip`); it depends on audacity3-openvino, the module that uses it.

## History (newest first)

- 0_git20250604 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
