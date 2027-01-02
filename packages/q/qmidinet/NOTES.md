# qmidinet

QmidiNet (rncbc): a MIDI network gateway. It sends the MIDI played into its ALSA sequencer ports (and JACK MIDI
ports, when turned on in Options) to UDP multicast group 225.0.0.37, port 21928 (IPv4; IPv6 optional), and puts
what other machines send to that group on its output ports; compatible with ipMIDI and multimidicast. A tray
icon and options dialog, or `--no-gui`.

Source: release v1.0.2 (2026-06-03), the latest; the tag archive (SourceForge carries the same release).
Licence: GPL-2.0-or-later (LICENSE).

## Decisions

- Upstream's defaults, named in the recipe: Qt 6, ALSA MIDI, JACK MIDI (PipeWire's libjack), IPv6, single
  instance; the setup step checks each landed in config.h.
- Checked: qmidinetUdpDevice.cpp, qmidinetAlsaMidiDevice.cpp, qmidinetJackMidiDevice.cpp and qmidinetOptions.cpp
  pass `clang++ -std=c++17 -fsyntax-only -march=x86-64` against Qt 6, alsa-lib and PipeWire's JACK headers;
  qmidinet.cpp and the options form need uic's header, not made here. Nothing was built.

## Network (servers ship inert)

- Nothing runs until the user starts QmidiNet: no service, no autostart entry (the install step checks).
- While it runs, it is network MIDI by design: its input socket is bound to every address on port 21928 (Qt's
  `bind(AnyIPv4, ShareAddress)`, whatever interface is chosen), so any host that can reach the machine can send MIDI
  into its ports, and MIDI played into its ports goes out to the local network (multicast TTL 1, loopback off).
  There is no remote control of the machine beyond MIDI, and nothing it receives is passed on until the user
  connects its output ports to a synth or program.
- Not restricted to this machine: a local-only filter would leave a network gateway with nothing to do. **For the
  maintainer**: if wanted, a source-address filter like new-session-manager's could make it local-only with an
  opt-in variable; not written.

## Default audio

QmidiNet makes no sound and connects no port itself (no jack_connect or ALSA subscription in its code): the user
connects its MIDI ports in a patchbay. Not tested on a running system.

## History (newest first)

- 1.0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
