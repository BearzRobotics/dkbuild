# easyeffects

Easy Effects (Wellington Wallace; GPL-3.0-or-later): effects for PipeWire applications' output and the microphone's
input (equalizer, compressor, limiter, noise reduction, echo cancelling, convolver, bass enhancer, ...). Version 8 is
Qt 6 + KDE Frameworks (Kirigami, Kirigami Addons, qqc2-desktop-style); the GTK 4 versions (7.x) are gone.

## The effects are LV2 plugins

EasyEffects does not carry most of its DSP: it loads LV2 plugins by URI with lilv at run time, and an effect whose
plugin is not installed shows as unavailable. So the plugin packages are `rundeps`:

- lsp-plugins: equalizer, compressor, limiter, gate, expander, filter, delay, loudness, multiband compressor/gate/limiter, spectrum
- calf: bass enhancer, crusher, deesser, exciter, reverb, stereo tools
- zam-plugins: maximizer (ZaMaximX2)
- mda-lv2: bass loudness
- x42-plugins: autotune (fat1)

calf, zam-plugins and x42-plugins are written by another helper at the same time (2027-01-01); mda-lv2 and
lsp-plugins were written with this recipe.

Built in: rnnoise (noise reduction), speexdsp, webrtc-audio-processing (echo canceller), zita-convolver (convolver),
libebur128, soundtouch, libbs2b (crossfeed), libmysofa, GSL, TBB.

DeepFilterNet's LADSPA plugin (`libdeep_filter_ladspa.so`, label `deep_filter_stereo`, the "Deep Noise Remover"
effect; src/deepfilternet.cpp opens it from LADSPA_PATH or /usr/lib/ladspa) is the deepfilternet package, in rundeps
since 2027-01-01 (written with it, batch 2 of docs/audio-plugins.md).

Not packaged (run-time optional, upstream lists them as optional): hush-mic (DPDFNet noise remover) and
rakarrack-plus (harmonizer). EasyEffects loads them if present, the rest works without.

## Default audio

Out of the box it uses the system's default output and input: `useDefaultOutputDevice` and `useDefaultInputDevice`
default to true (src/contents/kcfg/easyeffects_db_stream{outputs,inputs}.kcfg) and follow the default PipeWire sink and
source as they change. Nothing to set.

## Software centre

Desktop entry `com.github.wwmm.easyeffects.desktop` (catalog id com.github.wwmm.easyeffects): Name=Easy Effects,
GenericName=Equalizer, Compressor and Other Audio Effects, Comment=Simple audio effects,
Keywords=limiter;compressor;reverberation;equalizer;autovolume; (upstream). The install appends
audio;sound;effects;microphone;voice;noise;bass;headphones;pipewire;.

## History (newest first)

- 8.4.0 r1 (2027-01-01): deepfilternet added to rundeps (the Deep Noise Remover effect). Not built yet, so no
  release bump.
- 8.4.0 r1 (2027-01-01, the user: music apps): written. Not built.
