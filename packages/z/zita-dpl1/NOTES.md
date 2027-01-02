# zita-dpl1

Fons Adriaensen's look-ahead digital peak limiter as a JACK program (X11 GUI on clxclient): input gain, threshold
and release, with peak and gain-reduction meters; `-k N` gives N channels (1 to 16, default 1: ports `in_1`,
`out_1`). The same limiter as an LV2 plugin (1, 2 and 4 channels) is in zita-lv2.

Licence: GPL-3.0-or-later (every source file's header and COPYING).

## Decisions

- `-march=native` removed from the Makefile (a sed with its check); `-O2 -ffast-math` kept.
- No desktop entry upstream: files/zita-dpl1.desktop, with search words. No icon upstream: `audio-x-generic`.
- The doc/ quick guide goes to /usr/share/doc/zita-dpl1.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched) against the repository's
  headers.

## Default audio

A JACK client (`JackNoStartServer`); under PipeWire it runs on pipewire-libs' libjack.so.0. Upstream connects
nothing. patches/default-ports.patch connects, at start-up, channel i's output to the i-th physical playback port
where it exists, and the single channel of the default one-channel limiter to both the first and the second playback
port; found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)` instead of jackd's `system:playback_*`
names. PipeWire's libjack lists the default sink's ports first, so the limiter plays on the desktop's default output.
The inputs are left unconnected, as the maintainer decided for x42's JACK programs (JACK_AUTOCONNECT=2,
outputs only): a microphone connected straight through the effect to the speakers would howl. The user connects a
microphone or another program to the inputs in qpwgraph or Carla (with headphones for a live voice). The setup step
checks that the patch is in (`JackPortIsPhysical | JackPortIsInput`) and that no capture lookup
(`JackPortIsPhysical | JackPortIsOutput`) is left. Not tested on a running system.

## History (newest first)

- 0.3.3 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch (outputs only).
  Not built.
