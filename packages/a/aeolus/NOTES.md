# aeolus

Fons Adriaensen's Aeolus: a synthesized (not sampled) pipe organ, good enough for an organist to practise on. The
default instrument has three manuals and a pedal, five temperaments, tremulants, a church reverb and stereo (or
Ambisonic B-format) output; every stop's synthesis can be edited. Played from a MIDI keyboard (JACK MIDI port
`Midi/in` or the ALSA sequencer); an X11 interface (clxclient) or a text one (`-t`, readline). The organ itself comes
from the stops directory, package aeolus-stops, which aeolus depends on.

Licence: GPL-3.0-or-later (source headers; COPYING is the GPL-3 text).

## Decisions

- Stops: built to read `/usr/share/aeolus/stops` (a sed of main.cc's `-S` default, with its check; upstream's default
  is `./stops`, relative to wherever it is started). `/etc/aeolus.conf` holds `-u` (presets in the user's
  `~/.aeolus-presets`), as upstream's README asks binary packages to do and Debian does. aeolus reads that file only
  when `~/.aeolusrc` does not exist; with the built-in stops path, a user's own rc file still finds the stops.
  Neither file may have a blank line: readconfig() dereferences the NULL token strtok gives for one (upstream bug, not
  patched; the shipped file says so).
- patches/presets-fallback.patch: with `-u` and no `~/.aeolus-presets` yet, upstream reads nothing, and the
  instrument's `presets` file is also where its MIDI channel setup lives, so on a first start no keyboard would be
  mapped to a MIDI channel until the user set up the MIDI matrix. The patch reads the instrument's presets
  (`/usr/share/aeolus/stops/Aeolus/presets`) when the home file is missing; saving writes the home file as before.
  setup checks it is in (`if (! F && _uhome)`).
- The user-interface plugins `aeolus_x11.so` and `aeolus_txt.so` (dlopened from the path built in) go to
  `/usr/lib/aeolus`, as in Debian, not the Makefile's lib64.
- Makefile: `-march=native` and the install's `ldconfig` removed (seds with checks), as in Debian's patch.
- No desktop entry upstream: files/aeolus.desktop, with search words (organ, pipe organ, church, ...). No icon
  upstream: the theme icon `audio-x-generic`, as Debian.
- Waves: Aeolus computes a wavetable per pipe at each start (a few seconds) because the system stops directory is
  read-only; README (installed) explains copying the stops to the home for saved wavetables or voicing.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched) against the repository's
  JACK (pipewire), ALSA, X11, Xft, freetype headers, clthreads/clxclient 2.4.4/3.9.2 and zita-alsa-pcmi 0.6.1.

## Default audio

JACK is Aeolus's default (`-J`; `JackNoStartServer`, it never starts jackd); under PipeWire it runs on pipewire-libs'
libjack.so.0. Upstream connects nothing. patches/default-ports.patch connects `out.L` and `out.R`, after activation,
to the first two physical playback ports, found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)`
(both to the first on a mono device), not jackd's `system:playback_*` names, as geonkick and zita-at1 do here.
PipeWire's libjack lists the default sink's ports first, so the organ plays on the desktop's default output. Outputs
only: Aeolus has no audio input. The Ambisonic outputs (`-B`, four ports for a decoder) are left unconnected, and so
is the MIDI input (the user connects a keyboard; the ALSA sequencer port is there too). setup checks the patch is in.
With `-A`, Aeolus uses ALSA through zita-alsa-pcmi with device `default` (upstream's default, unchanged); that
library needs mmap access, and whether PipeWire's ALSA `default` gives it was not checked. Not tested on a running
system.

## History (newest first)

- 0.10.4 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-ports.patch (outputs only)
  and presets-fallback.patch. Not built.
