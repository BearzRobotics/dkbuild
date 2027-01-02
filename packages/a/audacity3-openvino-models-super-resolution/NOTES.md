# audacity3-openvino-models-super-resolution

AudioSR, "versatile audio super resolution" (Haohe Liu et al.): a latent diffusion model that restores the high
frequencies of band-limited audio (any kind of sound, up to 48 kHz), converted by Intel to OpenVINO IR for the
module's "OpenVINO Super Resolution" effect. Installed in `openvino-models/audiosr/` as the module reads it
(OVAudioSR.cpp): audiosr_encoder, audiosr_decoder, vae_feature_extract, vocoder, quant_conv, post_quant_conv
(.xml/.bin), mel_24000_cpu.raw, and the "basic" DDPM in `audiosr/basic/ddpm.{xml,bin}`.

- Source: Hugging Face Intel/versatile_audio_super_resolution_openvino at commit b98a5a9e (2025-06-04, its
  latest: the earlier commit's zips unpacked, mel_24000_cpu.raw under the name the module reads). 1.53 GB
  download and installed (decoder 267 MB, encoder 180 MB, vae_feature_extract 180 MB, vocoder 381 MB, basic DDPM
  516 MB). A large download, opted in by the maintainer (2027-01-01).
- Licence: the model card says MIT (Intel's conversion). Upstream: the AudioSR code (github.com/haoheliu/
  versatile_audio_super_resolution) is MIT, and the "basic" checkpoint on Hugging Face (haoheliu/audiosr_basic),
  from which the base networks and the basic DDPM come, is Apache-2.0: `MIT AND Apache-2.0`.
- **Not packaged: the "speech" DDPM** (`audiosr/speech/ddpm.{xml,bin}`, 516 MB, the effect's "Speech" model). Its
  upstream checkpoint (haoheliu/audiosr_speech on Hugging Face) states no licence at all; Intel's MIT label on the
  conversion cannot grant more than upstream did. A licence question for the maintainer (docs/audio-plugins.md).
  Without it the effect offers the "Basic" model only (`available_models` in OVAudioSR.cpp).

Where: /usr/lib/openvino-models, the directory Intel's module (audacity3-openvino) reads: `FileNames::BaseDir()`
+ "openvino-models", and on Linux BaseDir is the directory above Audacity's library directory (/usr/lib/audacity3
-> /usr/lib; cf. packages/a/audacity3/NOTES.md). The effect lists the model only when every file is there.
Pinned by the Hugging Face commit (`resolve/<commit>/<file>`, sha256 each): the repository has no releases; the
maintainer asked for the models pinned this way (2027-01-01), so the version is `0_git<date of the commit>`.
Data only (`!check`, `!strip`); it depends on audacity3-openvino, the module that uses it.

## History (newest first)

- 0_git20250604 r1 (2027-01-01, the user: start the OpenVINO chain for Audacity 3): written. Not built.
