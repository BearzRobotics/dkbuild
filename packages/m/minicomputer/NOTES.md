# minicomputer

Minicomputer (Malte Steiner): a standalone "industrial grade" digital synthesizer for experimental, industrial,
glitch and IDM sounds: eight multitimbral voices, each with three oscillators (many waveforms, FM), two filters,
six envelopes, modulation matrix and delay. Split into the engine `minicomputerCPU` (JACK audio, ALSA sequencer
MIDI) and the FLTK editor `minicomputer`, which starts the engine and talks to it over OSC (port 7770 by default;
`-port N` for more instances). Built here: both programs, the factory presets, the manual (PDF), an icon and a
desktop entry.

## Source

Release 1.41 (2010-01-31), the last; unmaintained. From SourceForge. The tarball has no top directory, so the
build steps run in /build itself (SPEC 5.3).

## Build

Upstream's SConstruct is Python 2 (print statements), which current SCons (Python 3) cannot read. It builds two
programs from fixed sources (cpu/main.c; editor/main.cpp, Memory.cpp, syntheditor.cxx) with jack, liblo, asound,
pthread and fltk; the build step compiles the same. Its flags `-msse -mfpmath=sse` (CPU), and the GCC-only
`-fwhole-program -funit-at-a-time -fpeel-loops -ftracer -funswitch-loops -fprefetch-loop-arrays` are left out;
`-O3 -ffast-math` (engine) and `-O3` (editor) are kept. Optional `k7`/`k8`/`core2`/`native` arch switches: not used.

## Source changes

- patches/jack-autoconnect.patch (cpu/main.c): upstream connects none of its outputs, so the engine is silent
  until the user patches it. After `jack_activate()` it now connects its "mix out left/right" ports to the first two
  ports from `jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsInput)` (the first one
  twice on a mono device), as the geonkick and guitarix recipes do; no `system:*` names.
- setup, cpu/main.c: the three OSC handlers take `void *data` where liblo's `lo_method_handler` has `lo_message`;
  clang 16+ rejects the function pointers (found by the syntax check). The parameter gets liblo's type (unused).
- setup, editor/Memory.h: `<unistd.h>` was commented out, but Memory.cpp calls `access(..., R_OK)`; glibc's
  libstdc++ headers brought it in, libc++'s do not.

## Decisions

- The factory presets go to /usr/share/minicomputer/factoryPresets. The editor keeps its memories in
  `~/.miniComputer` (it creates the folder); to start with the factory sounds:
  `cp /usr/share/minicomputer/factoryPresets/minicomputer*.txt ~/.miniComputer/` (what upstream's bash
  installpresets.sh does, with backups). Not done for the user: a package does not write into home directories.
- Desktop entry (files/minicomputer.desktop, ours: upstream has none) with the upstream XPM icon; Keywords for the
  software centre.

## Default audio

The engine is a JACK client (PipeWire's libjack here; jackd is never started) and now plays to the first two
physical playback ports (the patch above; PipeWire lists the default output first). Its eight single outputs and
two aux outputs stay unconnected, for routing. MIDI: an ALSA sequencer input port (opened on "hw", the sequencer),
not connected: the user connects a keyboard or sequencer. Not tested on a running system.

## Checked

With the patch and setup applied on a scratch copy (all checks pass): cpu/main.c passes `clang -fsyntax-only
-march=x86-64` (clang 23) against the repository's pipewire (JACK), liblo and alsa-lib headers, and the editor's
three files pass `clang++ -fsyntax-only` against FLTK 1.4.5's headers (the recipe's version) with libc++. Before the
changes: the three handler errors and three `R_OK` errors. Not checked: linking, the FLTK 1.4 editor at run time.

## Licences

GPL-3.0-or-later (COPYING; source headers "version 3 of the License, or (at your option) any later version").

## History (newest first)

- 1.41 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
