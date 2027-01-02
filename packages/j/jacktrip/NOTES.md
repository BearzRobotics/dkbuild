# jacktrip

JackTrip sends uncompressed, low-latency audio between computers over the internet or a LAN, so that musicians can
rehearse and play together from different places. One side runs a server (a peer server, `-s`, or a hub server for
many clients, `-S`), the others connect to it (`-c HOST`, or `-C HOST` to a hub). It has a command line and, with no
arguments, the "classic" Qt window (formerly QJackTrip). Audio goes through JACK (PipeWire's libjack here) or RtAudio
(ALSA, PulseAudio, JACK).

## Build

meson, Qt 6. Built: the classic window, the command line, JACK and RtAudio backends (RtAudio from the rtaudio
recipe, not upstream's subproject wrap; `--wrap-mode=nodownload` would refuse it anyway), libsamplerate, the OSC
control server and feedback detection (both on by upstream's default). The man page is made by help2man from
`jacktrip --help`, which needs no display (with arguments jacktrip is a QCoreApplication). The AppStream releases
are written from `releases/` by upstream's python script (python-jinja2, python-pyyaml). `buildinfo=v3.0.1` stands
in for the `git describe` a checkout would give.

Left out, with reasons:

- **Virtual Studio** (`-Dnovs=true`). It is a client for JackTrip Labs' hosted service: sign-in to their servers,
  their studio list, their web views (QtWebEngine, QtQuick). It is not a feature of the program on its own, and it
  would bring an account-based remote service into a default install. The classic interface (peer and hub
  connections to hosts the user names) is what is shipped. If the maintainer wants Virtual Studio, it needs
  qt6-qtwebengine, qt6-qtwebsockets, qt6-qtdeclarative, qt6-qtnetworkauth and qt6-qtshadertools, and `-Dnovs=false`.
- **The updater** (`-Dnoupdater=true`): it checks GitHub for new versions; upstream already turns it off on Linux,
  where packages are updated by the system.
- **WebRTC and WebTransport** (`-Dlibdatachannel=disabled`, `-Dmsquic=disabled`): they let browser clients join a
  hub server. Both are off in upstream's defaults and libdatachannel and msquic are not packaged.
- **weakjack** (`-Dweakjack=false`): loading libjack with dlopen at run time is for builds that may meet no JACK at
  all; here pipewire-libs provides libjack.

## Network (servers ship inert)

Nothing is started at install: no service, no autostart. A server (`-s`, `-S`, or Start in the window) listens only
while the user runs one; that is the program's purpose, and the user chooses the port (4464 by default) and, for a
hub, who may connect (`-A` and a credentials file for authentication, optional). A hub server also starts an OSC
control server (queue buffer, latency requests) on the next port up; it binds `QHostAddress::LocalHost` only
(src/OscServer.cpp), so only programs on this machine reach it. No change was needed.

## Default audio

JackTrip connects its ports by flags, not by name (src/JackAudioInterface.cpp): the physical capture ports
(`JackPortIsPhysical | JackPortIsOutput`) to its send ports, and its receive ports to the physical playback ports
(`JackPortIsPhysical | JackPortIsInput`). Under PipeWire those are the default source and sink. What the microphone
takes goes to the network, not to the local speakers; what arrives from the network is played. A hub server patches
its clients' audio to each other or to its own playback by the mode the user picks (`-p`); the "client echo" mode
sends a client its own audio back, on request. `--nojackportsconnect` turns all of it off. The RtAudio backend uses
the default input and output devices. No change was needed.

## Desktop entry

Upstream's org.jacktrip.JackTrip.desktop has no Categories and no Keywords; both are added (AudioVideo;Audio;Network;
and search words: rehearsal, band, remote, online, jam, network, ...). Its MimeType line registers jacktrip:// links,
which only Virtual Studio opens; without Virtual Studio such a link would start the command line with an argument it
does not take, so the line is removed.

## Licences

LICENSE.md: the project is MIT; the classic interface (src/gui, from QJackTrip) is GPL-3.0-or-later. The Faust
effects in src/*dsp.h are generated code under LGPL-2.1-or-later and GPL-2.0-or-later (their headers say so);
externals/oscpp is MIT with one file (endian.hpp) under BSL-1.0; externals/Simple-FFT is MIT. LICENSES/ holds the
texts (upstream's LGPL-3.0-only.txt is listed in its docs as the LGPL text, for Qt); AVC.txt (the H.264 patent notice) is about Virtual Studio's video on Windows and does not apply to this build,
but is installed with the rest as upstream ships it. The program as built links the GPL-3.0 interface, so the
binary as a whole is under GPL-3.0-or-later.

## Checks done while writing

The 88 C++ sources meson compiles for this configuration (src/ and externals/, without the WebRTC and
WebTransport files it leaves out) passed `clang++ -fsyntax-only` (C++20, x86-64,
libc++, musl headers, Qt 6 headers, RtAudio 6.0.1's header, ui headers from uic). Nothing was built.

## History (newest first)

- 3.0.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
