# ebumeter

Fons Adriaensen's loudness meters after EBU R128: `ebumeter`, a JACK program (X11 GUI on clxclient) showing
momentary or short-term loudness, integrated loudness and loudness range of its two inputs `in.L`, `in.R`; and
`ebur128`, a command-line program that prints the integrated loudness, loudness range and true peak of a sound file
(libsndfile; `--lufs` for absolute units). The PDFs in doc/ explain the measurement.

Licence: GPL-2.0-or-later (every source file's header and COPYING).

## Decisions

- `-march=native` removed from the Makefile (a sed with its check); `-O2 -ffast-math` kept.
- No desktop entry upstream: files/ebumeter.desktop, with search words (loudness, meter, EBU, LUFS, ...). No icon
  upstream: `audio-x-generic`.
- README and doc/ (quick guide, two PDFs) go to /usr/share/doc/ebumeter.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched) against the repository's
  headers.

## Default audio

A JACK client (`JackNoStartServer`); under PipeWire it runs on pipewire-libs' libjack.so.0. Upstream connects
nothing. patches/default-ports.patch connects, at start-up, `in.L` and `in.R` to the first two physical capture ports
(only `in.L` on a mono device), found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsOutput)` instead of
jackd's `system:capture_*` names. PipeWire's libjack lists the default source's ports first, so the meter measures
the default input (a microphone: speaking level for a podcast or a stream). To measure what another program plays,
connect its outputs to the meter in qpwgraph or Carla. Unlike zita-at1, zita-rev1 and zita-dpl1 (outputs only,
the maintainer's decision for x42's JACK programs, JACK_AUTOCONNECT=2), the input is connected here: a meter has no
output, so a microphone on it cannot feed back. Not tested on a running system.

## History (newest first)

- 0.5.1 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch. Not built.
