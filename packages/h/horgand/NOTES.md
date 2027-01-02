# horgand

horgand (Josep Andreu): a standalone organ synthesizer: FM-generated tonewheel-style drawbars, rotary, chorus,
reverb and delay effects, presets in banks, and an accompaniment section that plays WAV rhythm loops with a bass
line following the chords played. ALSA sequencer MIDI in; audio out through ALSA (the default), OSS or JACK.
FLTK interface. Built here: `horgand`, its data in /usr/share/horgand (the default bank, the rhythm list and the
loops), the man page, an icon and a desktop entry.

## Source

Release 1.14 (~2010), the last of the standalone program; from the project's SourceForge files (the project left
BerliOS when it closed). configure is generated (autoconf 2.61) and used as it is. There is also a
horgand-dssi 1.14.2 tarball (a DSSI plugin version) in the same files: not in this recipe (the inventory lists the
standalone program).

## Source changes

- patches/jack-physical-ports.patch (src/jackoutput.C): the JACK output connected to "alsa_pcm:playback_1/2",
  JACK 0.x's port names, which no server has today (so nothing was connected). It now takes the first two ports
  from `jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsInput)` (the first one twice on a
  mono device), as the geonkick recipe does.
- setup, src/organAudioOut.C: the ALSA output opened "plughw:0,0" (the first card); now "default" (PipeWire here).
- setup, src/organ.C: `#include <Fl/Fl_Preferences.H>`: the directory is `FL/` (only a case-insensitive file system
  finds `Fl/`).
- setup, src/HORGAN.cxx: `"(*"EXT")"` (an old fluid's output): C++11 reads `"(*"EXT` as a literal with a
  user-defined suffix, an error in clang. Spaces added (three places). Found by the syntax check.
- setup, src/Holrgan.h: struct Ch4's chord name field is 10 bytes for names of up to 11 characters plus the NUL:
  a buffer overflow. 12 bytes, as Debian's 03-buffer_overflow.patch (Ubuntu LP #891939).
- setup, man/horgand.1: the section was the placeholder "SECTION"; 1 (Debian's 01-fix_manpage.patch).

## Decisions

- Debian's other patches: explicit -lX11 for gold (configure's LIBS get it through fltk-config and -lXpm here; lld
  is not gold), and a configure.ac rewrite of the SSE test (they autoreconf; the generated configure is used here).
  configure adds `-msse` when /proc/cpuinfo lists sse (always on x86-64, whose baseline has SSE) and sets its own
  CXXFLAGS (`-O3 -fno-rtti -ffast-math ...`, no -march).
- Debian installs a wrapper that writes ~/.Horgand to choose JACK when jackd runs; not needed here: the default
  ALSA output is PipeWire ("default").
- Desktop entry (files/horgand.desktop, ours: upstream has none) with upstream's 128 px XPM icon, and Keywords.
- The horgand-dssi variant is not packaged here (see Source).

## Default audio

The audio output is chosen in the preferences (~/.Horgand, FLTK preferences); the default is ALSA, now the
"default" device, so it plays on the desktop's default output. With "Jack" it connects to the first two physical
playback ports (patch above; PipeWire's libjack lists the default output first). MIDI in: the ALSA sequencer
("default"), connected from the preferences. Not tested on a running system.

## Checked

With the patch and setup applied to a scratch copy of the tarball (all checks pass): every C++ file passes `clang++
-fsyntax-only -march=x86-64 -fno-rtti` (clang 23, libc++) against FLTK 1.4.5's headers and the repository's
alsa-lib, pipewire (JACK), libsndfile and libxpm headers. Before the changes: the Fl/ include and the three literal
errors. Not checked: configure, linking, the program at run time.

## Licences

GPL-2.0-only for the code (COPYING; the sources say "version 2 of the GNU General Public License"; Debian's
copyright file says GPL-2). The drum and bass WAV loops in data/ are of unknown origin: the README thanks their
authors but says the author cannot remember where he got them. They are shipped as upstream and Debian ship them;
the maintainer may decide to drop them (the organ works without; the rhythm section then has no loops).

## History (newest first)

- 1.14 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
