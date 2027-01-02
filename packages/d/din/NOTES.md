# din

DIN Is Noise (Jagannathan Sampath): a microtonal software synthesizer and musical instrument played with the
mouse and keyboard: a microtonal keyboard, drones (with orbits, gravity, modulation), Bezier-curve waveform,
envelope and modulation editors, binaural drones, a mondrian and other visual instruments, MIDI input and Tcl
scripting. SDL 1.2 + OpenGL interface. Built here: `din`, its factory data in /usr/share/din/factory, the desktop
entry and icons.

## Source

Release 66.3, the source tarball from dinisnoise.org (the download page lists `din-66.3.tar.gz` beside the
"evaluation" binaries for other systems; the source is GPL-2.0 and the README asks only that it not be used to
build binaries for Windows or macOS). The inventory's "65 (unverified)" is older; Debian has 58.1. configure and
Makefile.in are generated (used as they are).

## Build

configure with `CXXFLAGS="$CXXFLAGS -D__LINUX_ALSA__"`: the bundled RtAudio 4.1.1 and RtMidi are built for ALSA,
as upstream's README says (the alternative is `-D__UNIX_JACK__`, which Debian uses with its system RtAudio 5; this
din uses RtAudio 4's exception classes (RtError), and the packaged rtaudio 6.0.1 has none, so the bundled copy is
used). src/Makefile.am compiles with `-std=c++03 -ffast-math`, links `-ltcl8.6 -lSDL -lGL -lpthread -lrt -lasound`,
and strips the program itself (`strip`, llvm-objcopy here). No CPU flags.

## Source changes

- patches/alsa-default-device.patch (src/RtAudio.h, src/RtAudio.cpp; CRLF files, the patch keeps their CRLF):
  RtApiAlsa lists every card's hw devices first and ALSA's "default" device last (when it opens), and RtAudio's
  base class returns device 0 as the default, so din played on the first card's `hw:0,0`, bypassing PipeWire.
  RtApiAlsa now returns the "default" device as its default output and input device (din keeps "-1" in its
  settings for "the default device"). The user can still pick another device in din's settings.

## Decisions

- ALSA rather than JACK: DIN's JACK build exits when no JACK server answers and connects by device name; the ALSA
  "default" device is PipeWire here. MIDI input: the ALSA sequencer (RtMidi).
- Desktop entry: upstream's (pixmaps/din.desktop) has CRLF line ends, converted to LF at install; Keywords appended.
- The test cannot run the program (it opens an OpenGL window at once, no command-line mode): it checks that the
  program's libraries resolve and that its data is installed.

## Default audio

ALSA "default" (the patch above), i.e. the desktop's default output through PipeWire. Not tested on a running
system.

## Checked

Every C++ file and kiss_fft.c passes `clang++ -fsyntax-only -std=c++03 -march=x86-64` (clang 23, libc++) with
src/Makefile.am's flags and -D__LINUX_ALSA__, against the repository's tcl, sdl12-compat, glu, libglvnd and
alsa-lib headers: no errors, no changes needed. The patch applies to the tarball, and RtAudio.cpp compiles with it.
Not checked: configure, linking, anything at run time.

## Licences

- DIN Is Noise: GPL-2.0-only (COPYING; "released under GNU Public License 2.0" in the file headers).
- Bundled RtAudio and RtMidi (Gary P. Scavone): MIT-style (their header notices, installed as RtAudio-LICENSE).
- Bundled kiss_fft (Mark Borgerding): BSD-3-Clause (kiss_fft-LICENSE).

## History (newest first)

- 66.3 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
