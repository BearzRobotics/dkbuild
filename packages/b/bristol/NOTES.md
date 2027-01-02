# bristol

Bristol (Nick Copeland): a synthesizer emulation suite: about 50 vintage keyboards (Moog Mini, Memory, Voyager,
Sonic 6; ARP 2600, Odyssey, Axxe, Solina; Sequential Prophet 5/10/52/Pro-One; Oberheim OB-X/OB-Xa; Roland Juno 6,
Jupiter 8; Yamaha DX, CS-80; Korg Poly 800, Mono/Poly; Hammond B3; Vox Continental; Fender Rhodes; Bristol's own
"BME" synths...). Split into the engine `bristol` (audio and MIDI), the GUI `brighton` (X11) and the launcher
`startBristol` (e.g. `startBristol -mini`, `startBristol -b3`). Built here: the three programs, `bristoljackstats`,
the private library libbristolmidi (in /usr/lib/bristol), the emulator bitmaps and memories in /usr/share/bristol,
and the man pages.

## Source

Release 0.60.11 (2013), the last; from SourceForge (configure generated, libtool 2.4.2, used as they are).

## Source changes

Debian's patches (debian/patches of bristol 0.60.11-6, in patches/ unchanged):

- 01-export_statements.patch: startBristol no longer prepends /usr/local/lib etc. to LD_LIBRARY_PATH and PATH.
- 03-rm_alsa-iatomic.h.patch: alsa-lib removed `<alsa/iatomic.h>` (1.1.2); its include in audioEngineJack.c is
  dropped (the code that used it was already commented out).
- 04-gcc_10.patch: globals defined in headers (tentative definitions), which link only with -fcommon; GCC 10+ and
  clang default to -fno-common. Declared `extern` and defined once.
- 05-implicit-function-declaration.patch (Florian Weimer's C99 patch, also sent upstream): missing prototypes and
  implicit ints, errors in clang 16+ and GCC 14.

Setup seds, each with a check:

- bristol/Makefile.in: `-msse -mfpmath=sse` removed from the engine's flags (CPU flags; Debian's 02-disable_sse.patch
  does it in Makefile.am, which here would make make rerun automake).
- musl, found by compiling the whole tree with clang on the host after Debian's patches: `u_char` in
  brightoninternals.h (it includes only <stdio.h>; <sys/types.h> added), `__sched_priority` (glibc's internal
  name; `sched_priority`, three uses), `<sys/unistd.h>` (`<unistd.h>`), and strcpy() without `<string.h>` in
  inetClient.c.
- Default audio: include/bristol/bristol.h's default ALSA audio device `plughw:0,0` becomes `default`.

## Decisions

- configure finds OSS, ALSA, JACK (audio, JACK MIDI, JACK session) and X11; all are built. ALSA stays the default
  audio and MIDI driver (upstream's); Debian makes JACK the default (`--enable-jack-default-audio/-midi`), but
  bristol's JACK driver connects its outputs only with `-autoconn` (or BRISTOL_AUTOCONN=true), so ALSA "default"
  is the one that plays on the desktop's output with no options. `startBristol -jack -autoconn` uses JACK
  (PipeWire's libjack) and connects to the physical playback ports it finds with `JackPortIsPhysical`.
- `--libdir=/usr/lib/bristol` for libbristolmidi, as Debian: its only users are bristol and brighton, no headers are
  installed; the .la is removed. Its static archive, if libtool builds one, stays beside it.
- No desktop entry: upstream has none, and the emulators are chosen with startBristol's options (Debian ships only a
  menu file). The man pages are gzipped by upstream's install (bristol.1, with brighton.1 and startBristol.1 links).

## Default audio

Engine default: ALSA PCM "default" (change above), i.e. PipeWire; MIDI: the ALSA sequencer ("default", a port the
user connects a keyboard to). With `-jack -autoconn`: the first two physical playback ports (no `system:*` names).
Not tested on a running system.

## Checked

On the host, with Debian's four patches and the musl changes applied: configure (against a sysroot of the
repository's alsa-lib, pipewire and libx11 packages) and `make` compiled every file with clang 23 without errors;
only the final links failed (no libjack in the host's library path); `brighton -V` of that build prints
"Version 0.60.11". The recipe's setup was then run on a clean copy with the patches (all checks pass). Not checked:
the build in dkbuild's sandbox, the synthesizers at run time.

## Licences

GPL-3.0-or-later (COPYING: "licensed under the GPL, as noted in the file headers"; COPYING.GPL is GPL 3);
bristol/ringbuffer.c (from JACK) LGPL-2.1-or-later (Debian's copyright file).

## History (newest first)

- 0.60.11 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
