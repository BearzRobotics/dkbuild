# zita-at1

Fons Adriaensen's autotuner: a JACK program (X11 GUI on clxclient) that detects the pitch of a voice and retunes it,
live, to the nearest enabled note of the twelve (a scale is two clicks), or to the notes of a MIDI input (port
`pitch`), with speed, bias and offset controls. One mono input `in`, one mono output `out`. Its successor with
formant preservation is the LV2 plugin zita-at2 (package zita-lv2).

Licence: GPL-3.0-or-later. Every source file's header says GPL-3.0-or-later; the tarball's COPYING is the GPL-2
text. The headers are the grant, so they win.

## Decisions

- `-march=native` removed from the Makefile (a sed with its check); `-O2 -ffast-math` kept (upstream's sound).
- No desktop entry upstream: files/zita-at1.desktop, with search words (voice, autotune, pitch, singing). No icon
  upstream either (share/redzita.png is a 35x75 GUI picture), so the theme icon `audio-input-microphone`.
- The doc/ quick guide (HTML and screenshots) goes to /usr/share/doc/zita-at1.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched) against the repository's
  JACK (pipewire), X11, Xft, cairo, libpng, fftw headers and clthreads/clxclient/zita-resampler sources.

## Default audio

A JACK client (`JackNoStartServer`: it never starts jackd); under PipeWire it runs on pipewire-libs' libjack.so.0.
Upstream connects nothing: its ports wait for the user to connect them, and it has no option to name ports.
patches/default-ports.patch connects, at start-up, the mono output `out` to the first two physical playback ports
(both sides; the first one twice on a mono device), found with `jack_get_ports(..., JackPortIsPhysical |
JackPortIsInput)` instead of jackd's `system:playback_*` names, as geonkick does here. PipeWire's libjack lists the
default sink's ports first, so the autotuned voice plays on the desktop's default output (the user, 2027-01-01: apps
use the default audio output); under jackd these are system:playback_1/2. The MIDI port `pitch` is not connected.
The inputs are left unconnected, as the maintainer decided for x42's JACK programs (JACK_AUTOCONNECT=2,
outputs only): a microphone connected straight through the effect to the speakers would howl. The user connects a
microphone or another program to the inputs in qpwgraph or Carla (with headphones for a live voice). The setup step
checks that the patch is in (`JackPortIsPhysical | JackPortIsInput`) and that no capture lookup
(`JackPortIsPhysical | JackPortIsOutput`) is left. Not tested on a running system.

## History (newest first)

- 0.8.2 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch (outputs only).
  Not built.
