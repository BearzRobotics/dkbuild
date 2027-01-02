# audacity3-openvino-models-whisper-small-tdrz

Whisper small.en with tinydiarize speaker-turn tokens (English only), for the module's "OpenVINO Whisper Transcription" effect (speech to a label track, or translation to
English). Two parts: the whole model in whisper.cpp's ggml format (`ggml-small.en-tdrz.bin`, run by the whisper.cpp
1.9.6 linked into the module, cf. packages/a/audacity3/NOTES.md) and its encoder converted to OpenVINO IR (`ggml-small.en-tdrz-encoder-openvino.{xml,bin}`, whisper.cpp's
`models/convert-whisper-to-openvino.py`), which whisper.cpp runs through OpenVINO (`WHISPER_OPENVINO`) on the
device chosen in the effect. The module lists the model only when all three files are in /usr/lib/openvino-models
(`is_whisper_model_present`).

- Source: Hugging Face Intel/whisper.cpp-openvino-models at commit d0c3075c (2024-04-15, its latest; the zip was
  uploaded on 2024-03-01 and is unchanged since): `ggml-small.en-tdrz-models.zip`, unpacked. 609 MB download, 664 MB installed.
- Licence: MIT (the model card; OpenAI's Whisper code and weights are MIT).
- tinydiarize (Akash Mahajan, github.com/akashmjn/tinydiarize, MIT): Whisper small.en fine-tuned to emit a
  speaker-turn token; the module's transcription then alternates between two label tracks at each turn
  (OVWhisperTranscription.cpp, `small.en-tdrz`). English only. The fine-tuned weights are MIT like the project.

- The same repository has medium (2.1 GB) and large-v1/v2/v3 (4.3 GB each) zips, which the module would list
  too; not packaged (not asked for; each could be a package of the same shape).

hostdeps: unzip.

Where: /usr/lib/openvino-models, the directory Intel's module (audacity3-openvino) reads: `FileNames::BaseDir()`
+ "openvino-models", and on Linux BaseDir is the directory above Audacity's library directory (/usr/lib/audacity3
-> /usr/lib; cf. packages/a/audacity3/NOTES.md). The effect lists the model only when every file is there.
Pinned by the Hugging Face commit (`resolve/<commit>/<file>`, sha256 each): the repository has no releases; the
maintainer asked for the models pinned this way (2027-01-01), so the version is `0_git<date of the commit>`.
Data only (`!check`, `!strip`); it depends on audacity3-openvino, the module that uses it.

## History (newest first)

- 0_git20240415 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
