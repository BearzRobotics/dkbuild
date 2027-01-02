# tony

Tony (Centre for Digital Music, QMUL): an application for pitch and note transcription of monophonic recordings,
made for singing. It runs pYIN on a recording and shows the pitch track and the notes over a spectrogram, lets the
user correct them (pick another pitch candidate, split, merge, move notes), plays them back against the audio and
exports the notes and pitch as CSV, MIDI or SV layers. Good for looking at one's own singing: which notes were sharp
or flat, where the pitch wobbled.

2.1.1 (December 2019) is the latest release; its GitHub release (sonic-visualiser/tony) was published 2025 with the
source asset used here. Qt 5 (qmake, driven by autoconf): the code is the Sonic Visualiser 3.x/4.0-era svcore/svgui
/svapp (QRegExp etc.), which predates Qt 6. The build is autoconf's configure (checks libraries with pkg-config,
writes config.pri) which then runs `qmake-qt5 -r tony.pro`; install uses qmake's INSTALL_ROOT.

Tony carries its own copies of the Vamp SDK (compiled in, vamp-plugin-sdk-files.pri: no option to use the system's)
and of its two plugins, pYIN and chp (Constrained Harmonic Peak, MIT), built as /usr/lib/tony/pyin.so and chp.so, the
private path Tony loads them from, so it does not need vamp-plugin-pyin. Unlike sonic-visualiser 5, no capnproto.

Dependencies: configure's required ones (bz2, fftw3 and fftw3f (both from fftw), sndfile, samplerate, rubberband,
sord, serd, lrdf, oggz, fishsound, mad, id3tag, opusfile) and the optional ones, all built: liblo, portaudio, JACK
(PipeWire's; loaded with dlopen, DYNAMIC_JACK), libpulse, X11 (its X error handler). Plus Qt 5 base and svg.

The installed desktop file is upstream's tony.desktop (Keywords include "singing"); qmake installs the scalable
icon and the recipe adds the PNG sizes from icons/. No AppStream metainfo upstream.

Default audio devices (2027-01-01, the user: apps must use the system's default input and output): upstream's
default audio driver setting is "" (auto), and bqaudioio's AudioFactory then tries JACK first, then PulseAudio, then
PortAudio. With PipeWire's libjack installed, JACK succeeds, and JACKAudioIO connects to the first physical
(hardware) ports, not to the device the desktop's sound settings chose. The package ships
`/etc/xdg/sonic-visualiser/Tony.conf` (files/audio-default.conf) with `[Preferences] audio-target=pulse`: QSettings
reads it when the user's own settings have no value (Qt 5 and 6 here are configured with sysconfdir /etc/xdg).
PulseAudioIO connects its record and playback streams with no device name, so the server's (PipeWire's) default
source and sink are used. Changing the driver in Preferences overrides it per user.

## History (newest first)

- 2.1.1 r1 (2027-01-01, the user: voice/singing apps, "add Tony too"): written. Not built.
