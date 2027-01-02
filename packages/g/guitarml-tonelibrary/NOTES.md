# guitarml-tonelibrary

GuitarML's ToneLibrary: neural captures ("tones", JSON model files) of guitar amps and pedals, one directory per
GuitarML plugin, installed to /usr/share/guitarml/ToneLibrary/:

- Proteus/ (16 models, LSTM): Blackstar HT40, Fender Blues Jr and Princeton, Dumble kit, Mesa Mini Rec, Boss MT-2,
  Tube Screamer TS9, Big Muff, ProCo Rat, Rockman and more. For the proteus package: in Proteus, "Load Tone Folder"
  and pick this directory.
- NeuralPi/ (30, LSTM; NeuralPi is not packaged; the same LSTM layout Proteus reads, not checked in Proteus),
  SmartAmp/ (22, WaveNet, for SmartGuitarAmp/SmartGuitarPedal), SmartAmpPro/ (14): for GuitarML plugins that are
  in docs/audio-plugins.md's leftovers batch, not yet packaged. Each directory's models work only in its plugin
  (upstream README).

Not usable in ratatouille-lv2, neuralrack, aida-x or neural-amp-modeler-lv2: their RTNeural/AIDA-X JSON is a different
layout (Keras-style "layers"), and these are PyTorch state_dicts.

## Source

The v1.0 tag's archive (release "Proteus", 2022-10-11; the repository's only version tag, v2 and v3 are older
SmartAmp ones): 3.2 MB packed, 89 files, 7.6 MB installed. The repository has later commits (2022-11, 2024-01), not
used (releases only).

Not packaged: the v1.0 release's assets (40 single .json files, Proteus_Tones.zip 2.6 MB, Proteus_Tone_Packs.zip
11 MB, Community_Video_Tones_Oct22_2022.zip 0.8 MB). They are not in the repository's tree; the repository's LICENSE
covers what is in it, and no licence is stated for the assets (community-contributed captures among them). **The
maintainer's call** whether the repository's GPL-3.0 is taken to cover the release assets too; then they would be a
second source here.

## Licences

GPL-3.0 (the repository's LICENSE, installed; the model files carry no notices of their own, so GPL-3.0-only). The
models are captures of commercial amps and pedals; brand names appear only in the file names.

## Add-on

files/org.fenriros.tones.GuitarMLToneLibrary.metainfo.xml extends `proteus` (the proteus package's desktop file
name).

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
