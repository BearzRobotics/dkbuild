# praat

Praat ("doing phonetics by computer", University of Amsterdam): records and analyses speech and singing: pitch
contour, formants, intensity, jitter/shimmer/HNR (the Voice Report), spectrograms; also speech synthesis,
manipulation (change pitch and duration), TextGrid labelling, scripting. The GTK 3 edition.

## Source and build

- Upstream publishes the source as the GitHub tag archive of praat/praat.github.io (about 160 MB: it carries the
  test and documentation trees). The release assets are binaries only.
- Built with upstream's top-level Makefile (`make PRAAT_COMPILER=clang`), as HOW_TO_BUILD_ONE.md says. The tree also
  has a meson.build (2026-11), but it hard-codes `-L/usr/lib/x86_64-linux-gnu` and its Android branch is broken; the
  Makefile is what upstream builds and tests with, and what `make install` (desktop file, metainfo, icons, bash
  completion) belongs to.
- Audio: the default (ALSA + JACK + PulseAudio). JACK is PipeWire's libjack.
- Praat links its own copies of the libraries in `external/` (espeak-ng, FLAC, LAME, mpg123's mp3 decoder, Vorbis,
  opusfile, PortAudio, GSL, GLPK, CLAPACK, whisper.cpp, BLAKE3, xlsxio, expat, zlib): the Makefile builds them as
  static archives and links them in; several are modified for Praat (espeak's data is compiled in, PortAudio has
  Praat's own host-API changes). Not unbundled: that would be a large patch to upstream's build for a program that
  upstream tests only in this form. Their licences are all GPL-3.0-compatible (BSD, MIT, zlib, LGPL, GPL-3.0).
- Tests: the two suites upstream's CI runs (`test/` and `dwtest/`, `--run ...runAllTests_batch.praat`), run with
  the GUI binary in batch mode. If the sandbox turns out to need a display for them after all, the fix is to build
  the "barren" edition for the check as upstream's CI does (`make PRAAT_GRAPHICS=barren PRAAT_AUDIO=none`), not to
  skip them.

## Default audio devices (2027-01-01, the user: apps use the system default in and out)

- Output: upstream's Linux default output sound system is PulseAudio (`kMelder_outputSoundSystem::DEFAULT` =
  PULSEAUDIO in melder/melder_enums.h), which is PipeWire's pulse server here: already the desktop's default sink.
  Unchanged.
- Input: recording goes through PortAudio (ALSA host API first, then JACK). Upstream's SoundRecorder starts on the
  first input device in PortAudio's list (`theControlPanel.inputSource = 1`), usually a raw `hw:` card, not the
  desktop's choice. The package (sed in setup, foned/SoundRecorder.cpp) starts on `Pa_GetDefaultInputDevice()`
  instead: PortAudio's ALSA back end makes the ALSA "default" device its default, and pipewire's
  99-pipewire-default.conf routes that to PipeWire's default source. Done once per run, so a device the user picks
  in the recorder is then kept, as upstream keeps it.

## Add-on content (2027-01-01)

Praat has no separately released, versioned content bundles. Plug-ins are third-party folders (`plugin_*`) that
Praat reads only from the user's preferences folder (`~/.config/praat`), and the speech-recognition models
(whisper.cpp `ggml-*.bin`, Silero VAD) are read only from its `models` subfolder: there is no system-wide folder a
package could install into without patching Praat. None packaged.

## Desktop entry

Upstream's main/praat.desktop, installed as org.praat.Praat.desktop (the id of the metainfo):
`Name=Praat Speech Analyzer`, `Comment=Analyze, synthesize and manipulate speech`,
`Keywords=audio;sound;speech;phonetics`.

## History (newest first)

- 7.0.04 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
