# audacity3-openvino-models-noise-suppression

Intel's noise-suppression-denseunet-ll-0001 from the Open Model Zoo: low-latency (< 40 ms) speech noise
suppression, a UNet with DenseNet blocks trained on the DNS-Challenge data. One of the three models of the
module's "OpenVINO Noise Suppression" effect (the DeepFilterNet ones are audacity3-openvino-models-deepfilternet),
read from `openvino-models/noise-suppression-denseunet-ll-0001.{xml,bin}` (OVNoiseSuppression.cpp).

- Source: storage.openvinotoolkit.org, open_model_zoo/2023.0/models_bin/1/…/FP16, the files the module's Linux
  build guide downloads. A release of the Open Model Zoo (2023.0), so the version is 2023.0. 9.3 MB.
- Licence: Apache-2.0 (Open Model Zoo; the model's model.yml carries the Apache-2.0 header).

Where: /usr/lib/openvino-models, the directory Intel's module (audacity3-openvino) reads: `FileNames::BaseDir()`
+ "openvino-models", and on Linux BaseDir is the directory above Audacity's library directory (/usr/lib/audacity3
-> /usr/lib; cf. packages/a/audacity3/NOTES.md). Data only (`!check`, `!strip`); it depends on audacity3-openvino.

## History (newest first)

- 2023.0 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
