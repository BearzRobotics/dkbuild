# minuet

KDE Minuet (KDE Gear 26.12.0): ear training (intervals, chords, scales, rhythm) and, since the Qt 6/Kirigami
rewrite, "read and sing" exercises that listen through the microphone (aubio pitch detection,
src/plugins/aubiomicrophoneinputcontroller) and give live pitch and timing feedback.

- Sound: plays through libfluidsynth with a General MIDI soundfont. Minuet ships its own, GeneralUser-v1.47.sf2
  (31 MB, in the release tarball, src/plugins/fluidsynthsoundcontroller/), installs it to
  /usr/share/minuet/soundfonts and looks only for that file name there (locateSoundFont()). So it needs none of our
  soundfont-* packages. It is kept as upstream ships it: pointing the name at our soundfont-generaluser-gs (2.0.3, a
  newer release of the same soundfont) would save 31 MB but play a different set than the one Minuet was made with.
  The tarball has no licence text for the soundfont; GeneralUser GS is free to use and redistribute (S. Christian
  Collins' licence, the one packages/s/soundfont-generaluser-gs installs for 2.0.3).
- Default audio devices (the user, 2027-01-01: every voice/singing app uses the system default in and out of the
  box): upstream's default already does. Output: FluidsynthSoundController starts FluidSynth's "pulseaudio" driver
  first and falls back to "alsa" (fluidsynthsoundcontroller.cpp), never JACK; neither sets a device, so FluidSynth
  uses the PulseAudio server's default sink (PipeWire's default on FenrirOS), or ALSA's "default" PCM. Our
  fluidsynth is built with libpulse and ALSA. Microphone: QMediaDevices::defaultAudioInput() unless the user picked
  another input in Minuet (aubiomicrophoneinputcontroller.cpp), through Qt Multimedia's PulseAudio/PipeWire backend.
  Nothing changed in the source.
- No separately released content: the exercises and definitions (data/) are in the tarball; no add-on packs exist.
- Dependencies checked against CMakeLists.txt: Qt6 Core Gui Qml Quick QuickControls2 QuickEffects (qtdeclarative)
  Multimedia Svg; fluidsynth >= 2.5.3 (we have 2.6.4); aubio; KF6 CoreAddons Kirigami I18n Crash DocTools
  QQC2DesktopStyle; KirigamiAddons.
- No tests upstream: `!check`.

## History (newest first)

- 26.12.0 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
