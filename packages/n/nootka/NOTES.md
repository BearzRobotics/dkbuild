# nootka

Nootka: learn classical score notation; plays notes and listens to an instrument or the voice through the
microphone (pitch detection from Tartini, src/libs/sound/tartini). Its instruments are guitars, bass, piano,
bandoneon, sax and ukulele; singing works with "other instrument" (no instrument), there are no voice-specific levels.

- Version: 2.0.2 (2021-08) is the latest release; upstream's master (2025) is unreleased work. Qt 5 only: the source
  says so itself (src/CMakeLists.txt: "Nootka is not compatible with Qt 6 - needs porting"). All the Qt 5 modules it
  needs are in the tree (qtbase with Widgets/PrintSupport/Network, qtdeclarative, qtquickcontrols2, qttools for
  Qt5LinguistTools/lrelease; QML at run time: qtquickcontrols for QtQuick.Dialogs 1.2, qtgraphicaleffects).
- Source: the GitHub release tag (upstream's homepage also has a SourceForge tarball, which Void uses).
- Audio: ALSA, PulseAudio (libpulse) and JACK (PipeWire's libjack, from pipewire-devel) are all found and enabled by
  CMakeLists.txt when their headers exist. fftw (fftw3f), libvorbis/libogg, soundtouch from the system. RtAudio 5.1.0
  and RtMidi are compiled in from src/libs/sound/rt (Nootka's copies; on Linux it always builds these, there is no
  switch for a system RtAudio, and rtaudio is not packaged). RtMidi's licence file is installed.
- Default audio devices (the user, 2027-01-01: every voice/singing app uses the system default in and out of the
  box): upstream's default already does. src/libs/sound/trtaudio.cpp: with "JACK" off (the default, setting
  JACKorASIO=false) and /usr/bin/pactl or /usr/bin/pipewire-pulse present, RtAudio uses its PulseAudio API; with no
  device chosen (inDeviceName/outDeviceName empty) it opens RtAudio's default input and output, i.e. the PulseAudio
  server's default source and sink, which on FenrirOS is PipeWire's default (what the desktop's sound settings pick).
  Without pactl it falls back to ALSA and its "ALSA default" entry (RTAUDIO_ALSA_USE_DEFAULT), also the default.
  libpulse (which installs pactl) is a rundep so the PulseAudio path is taken. Nothing changed in the source.
- Private libraries libNootkaCore/libNootkaSound go to /usr/lib/nootka, found through the executable's rpath.
- Update check: built with upstream's default ENABLE_UPDATER=ON (src/updater): it checks Nootka's site for a new
  version, on by default ("enableUpdates" setting, can be turned off in the preferences). Left as upstream ships it;
  the maintainer may prefer -DENABLE_UPDATER=OFF for a distribution package.
- Install-time scripts: the install step runs packaging/make-chlog.sh through `sh` (it only writes changelogs for
  .deb/.rpm into the build dir; execute_process does not fail the install if it does).
- No separately released content: levels, sounds (ogg samples) and fonts are in the source tarball; the GitHub and
  SourceForge releases hold only builds of the program.

## History (newest first)

- 2.0.2 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
- 2.0.2 r1 (2027-01-01): built with ENABLE_UPDATER=OFF (upstream ON): the package is updated by apk; the checker
  contacted nootka's website. Desktop Keywords added for the software centre's search. Not built.
