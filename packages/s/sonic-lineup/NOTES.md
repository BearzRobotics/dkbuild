# sonic-lineup

Sonic Lineup (Chris Cannam, Queen Mary University of London, Centre for Digital Music): open several recordings of
the same piece (performances, takes, versions), and it aligns them in time (MATCH) and shows them one above the
other as waveforms, spectrograms, pitch tracks (pYIN), chromagrams (NNLS Chroma) or key and tuning views, playing
any of them from the same point. A sibling of Sonic Visualiser on the same libraries (svcore, svgui, svapp).

Catalog id: `sonic-lineup` (its desktop file, sonic-lineup.desktop). A host, but of its own plugins only: it sets
VAMP_PATH to /usr/lib/sonic-lineup (main.cpp, setupMyVampPath), so the Vamp add-ons in /usr/lib/vamp do not reach it
and none extends it.

## Source

1.1 (2020-08-18), the latest release: the release asset sonic-lineup-1.1.tar.gz, which has every component its
repoint script would clone (svcore, svgui, svapp, bqvec, bqfft, bqresample, bqaudioio, bqaudiostream,
bqthingfactory, dataquay, piper, piper-vamp-cpp, checker, the Vamp SDK, and the plugins MATCH, pYIN, NNLS Chroma,
QM, Azi and Tuning Difference). No repoint executable is in it, so configure does not try to fetch anything.

## Build

Autoconf configure (shipped, generated) checks the libraries with pkg-config, writes config.pri and runs `qmake -r`
on Qt 5 (qmake-qt5; upstream never moved Lineup to Qt 6). Then make builds the libraries, the plugins, the app and
svcore's four QtTest suites, which run as a post-link step (QMAKE_POST_LINK), so a failing test stops the build
(QT_QPA_PLATFORM=offscreen in case one asks for a platform).

One change, in configure and configure.ac: C++17 instead of C++14, because Cap'n Proto 1.x's headers refuse older
standards (piper-vamp-cpp serialises with Cap'n Proto; `capnp compile` runs at build time, hence capnproto as a
hostdep). The code uses nothing C++17 removed.

Dependencies: those of Sonic Visualiser's svcore (bzip2, fftw, libsndfile, libsamplerate, rubberband, serd, sord,
lrdf, liboggz, libfishsound, libmad, libid3tag, opusfile, liblo, portaudio, PulseAudio, ALSA, JACK headers from
pipewire-devel; JACK is opened with dlopen, DYNAMIC_JACK), Qt 5 with qtsvg, and Boost for NNLS Chroma.

## Default audio

Sonic Lineup plays through svapp's bqaudioio, whose driver comes from the `[Preferences] audio-target` setting
(organisation "sonic-visualiser", application "Sonic Lineup", main.cpp); unlike Sonic Visualiser it has no driver
choice in its preferences dialog. Upstream's default (empty: auto) tries JACK first, which under PipeWire connects
to the first hardware ports rather than the desktop's chosen output. files/audio-default.conf, installed as
`/etc/xdg/sonic-visualiser/Sonic Lineup.conf` (QSettings' system-wide file), sets `pulse`: the sound server's
default output, as sonic-visualiser's recipe does.

## Search words

Upstream's Keywords (audio; sound; visualiser; sonic;) say nothing of what it is for; compare, alignment,
recordings, performance, pitch and chroma are added.

## Licences

GPL-2.0-or-later: the app, svcore, svgui, svapp, MATCH, pYIN, NNLS Chroma, QM Vamp plugins, Tuning Difference. MIT:
the bq* libraries, dataquay, piper, piper-vamp-cpp, checker, constant-q-cpp, Azi, the Vamp SDK. BSD-3-Clause:
KissFFT (inside the Vamp SDK and qm-dsp). Each component's COPYING is installed as COPYING.<component>.

## Not checked

Not compiled here (the workstation has no Qt 5 or Cap'n Proto headers installed). What may need a look in the first
build: the 2020 code against clang 23, libc++ and Qt 5.15.18; Cap'n Proto 1.6's generated code with piper-vamp-cpp's
2020 serialisation code.

## History (newest first)

- 1.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
