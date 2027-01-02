# zita-rev1

Fons Adriaensen's reverb as a JACK program (X11 GUI on clxclient): a feedback-delay-network reverb after the one in
Aeolus, with two parametric equalisers in the feedback path, dry/wet mix, and a stereo mode (inputs `in.L`, `in.R`,
outputs `out.L`, `out.R`) or a first-order Ambisonic mode (`-B`: B-format outputs `out.W/X/Y/Z`).

Licence: GPL-3.0-or-later. Every source file's header says GPL-3.0-or-later; the tarball's COPYING is the GPL-2
text. The headers are the grant, so they win.

## Decisions

- `-march=native` removed from the Makefile (a sed with its check); `-O2 -ffast-math` kept (upstream's sound).
- No desktop entry upstream: files/zita-rev1.desktop, with search words (reverb, voice, singing, ...). No icon
  upstream (share/redzita.png is a GUI picture): the theme icon `audio-x-generic`.
- The doc/ quick guide goes to /usr/share/doc/zita-rev1.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched) against the repository's
  headers.

## Default audio

A JACK client (`JackNoStartServer`); under PipeWire it runs on pipewire-libs' libjack.so.0. Upstream connects
nothing. patches/default-ports.patch connects, at start-up and in stereo mode, `out.L` and `out.R` to the first two
physical playback ports (the first one twice on a mono device), found with `jack_get_ports(..., JackPortIsPhysical |
JackPortIsInput)` instead of jackd's `system:playback_*` names. PipeWire's libjack lists the default sink's ports
first, so the reverb plays on the desktop's default output. In Ambisonic mode (`-B`) the B-format outputs are left
unconnected (they need a decoder, not speakers).
The inputs are left unconnected, as the maintainer decided for x42's JACK programs (JACK_AUTOCONNECT=2,
outputs only): a microphone connected straight through the effect to the speakers would howl. The user connects a
microphone or another program to the inputs in qpwgraph or Carla (with headphones for a live voice). The setup step
checks that the patch is in (`JackPortIsPhysical | JackPortIsInput`) and that no capture lookup
(`JackPortIsPhysical | JackPortIsOutput`) is left. Not tested on a running system.

## History (newest first)

- 0.2.2 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch (outputs only).
  Not built.
