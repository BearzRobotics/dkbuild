# xtuner

XTuner: Hermann Meyer's (brummer10, Guitarix) standalone tuner, a JACK program with an X11/Cairo window drawn with his
libxputty toolkit; the successor of gxtuner (archived). Guitarix's pitch tracker with a low/high cut in front, several
temperaments and a reference-pitch setting; NSM (Non Session Manager) support through liblo. For instruments and for
singing practice (the user, 2027-01-01: every plugin for the audio apps; voice first).

## Source

v1.0 (2020-09-28) is the only release (the "master" release on GitHub is a pre-release built from a branch, not
used). Its asset XTuner_1.0.tar.gz holds the tag with the libxputty submodule already in place (libxputty commit
c976c226, the one the tag records), so no separate libxputty source is needed. libxputty is compiled into the program
as a static library and not packaged on its own (each brummer10 project pins its own libxputty commit).

## Licences

LICENSE (GPL-2.0) with the sources' "version 2 ... or (at your option) any later version": GPL-2.0-or-later.
libxputty is 0BSD; its bundled xdgmime is AFL-2.0 OR LGPL-2.0-or-later. It links the system's zita-resampler
(GPL-3.0-or-later), which is compatible with GPL-2.0-or-later.

## Build choices

- `make LD=ld.bfd`: libxputty 2020 turns its PNG images into objects with `$(LD) -r -b binary` only (newer libxputty
  prefers `xxd -i`). lld cannot do that without an emulation and an ELF input; GNU ld (binutils) can, as for guitarix.
- CPU flags: src/Makefile reads -msse3/-msse2 from /proc/cpuinfo, but under `ifeq ($(UNAME), Linux)` with UNAME never
  set, so none are added; SSE_CFLAGS is given empty anyway. Our CXXFLAGS come first from the environment (the Makefile
  appends -O2 -ffast-math ...).
- libc++: low_high_cut.cc (included into xtuner.cpp) calls `std::tan` with only <math.h> included; a sed adds
  `#include <cmath>` (checked with clang++ -fsyntax-only against libc++ and the repository's headers: the only other
  error was libxputty's generated image header, which the build makes).
- `make -C src install`: the top Makefile's install would also run libxputty's install target (empty in this
  version).
- The desktop file (XTuner.desktop, Icon=XTuner in /usr/share/pixmaps) gets Keywords=tuner;pitch;singing;voice;guitar;
  for the software centre (dkde issue #4).

## Default audio

Upstream registers in_0 and out_0 and connects nothing, so the tuner hears nothing until the user connects it.
patches/xtuner-default-input.patch connects in_0, after `jack_activate`, to the first port of
`jack_get_ports(client, NULL, JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsOutput)`: the first physical
capture port, never a `system:capture_N` name (see packages/g/geonkick/NOTES.md). PipeWire's libjack lists the default
source's ports first (cf. guitarix/NOTES.md), so it is the system's default input; under jackd it is
system:capture_1. It does this only when no session manager runs it (NSM restores its own connections). out_0, the
input copied through, is left unconnected so a microphone is not played to the speakers. The patch was checked to apply
and compile (clang++ -fsyntax-only); not tested on a running system.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
