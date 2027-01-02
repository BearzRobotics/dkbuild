# whisper.cpp-model-large-v3-turbo-q5-0

OpenAI's Whisper large-v3-turbo model (809M parameters, multilingual: transcribes about 99 languages; unlike the other
four it was not trained to translate), converted to whisper.cpp's ggml format and quantized (q5_0): the large-v3 model
with a pruned decoder: close to large-v3's accuracy, much faster than it; the most accurate of the five. Used by
vamp-plugin-whisper (IRCAM's Whisper Vamp plugin: speech to text markers in Sonic Visualiser, Audacity 3 and
Partiels), which this package depends on so that installing it from the software centre gives a working model.

## Source

Hugging Face ggerganov/whisper.cpp, the repository of whisper.cpp's converted models, at commit 5359861c (2024-10-29, its
latest): `resolve/<commit>/ggml-large-v3-turbo-q5_0.bin`, sha256 from the file (the same as the repository's LFS object id). The
repository has no releases; pinned by commit as the other model packages (cf.
packages/a/audacity3-openvino-models-whisper-base), so the version is `0_git20241029`. Opted in with the large
downloads (2027-01-01, the maintainer: "Whisper models"). Download 574 MB, installed as it is.

## Licence

MIT: OpenAI publishes Whisper's code and weights under the MIT License; the ggml conversion and quantization by the
whisper.cpp project are distributed under MIT too (the repository's model card says `license: mit`).
vamp-plugin-whisper installs the notices (ThirdPartyNotices.txt).

## Where

/usr/share/whisper.cpp/models/ggml-large-v3-turbo-q5_0.bin. vamp-plugin-whisper reads its models from there (its recipe points the
plugin's model folder there), and whisper.cpp's own programs take the file with `-m`. Not the same files as the
audacity3-openvino-models-whisper-* packages: those hold unquantized ggml models and an OpenVINO encoder in
/usr/lib/openvino-models, which the plugin does not list (it looks for the five quantized file names below).
Data only (`!check`, `!strip`).

The five model packages, the order the plugin lists them in its "Model" parameter: base-q5-1 (the default, brought
by the plugin), tiny-q5-1, small-q5-1, medium-q5-0, large-v3-turbo-q5-0. Bigger is more accurate and slower.

## History (newest first)

- 0_git20241029 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
