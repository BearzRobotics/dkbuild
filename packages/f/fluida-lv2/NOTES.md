# fluida-lv2

Fluida.lv2: Hermann Meyer's (brummer10, Guitarix) LV2 instrument that plays SF2 soundfonts through the system's
FluidSynth library (fluidsynth), with an X11/Cairo UI drawn with his libxputty toolkit: soundfont and instrument
selection per MIDI channel (a channel matrix editor), FluidSynth's reverb and chorus, Scala scale (.scl) and keyboard
mapping (.kbm) tuning through libscala-file. One LV2 bundle, /usr/lib/lv2/Fluida.lv2; no standalone program.
It loads no soundfont by itself: the user picks one (the soundfont-* packages install theirs in
/usr/share/soundfonts; the README explains adding that folder to the file dialog's places through user-dirs.dirs).

## Source

v0.9.6 (2026-11-02) is the newest release. Its asset Fluida.lv2-v0.9.6-src.tar.xz is the tag with the libxputty
submodule in place at 439d5cd5, the commit the tag records. libxputty is compiled in as a static library and not
packaged on its own (each brummer10 project pins its own commit).

## Licences

LICENSE is GPL-2.0 and the sources say "version 2 ... or (at your option) any later version": GPL-2.0-or-later.
tooltip.cc is BSD-3-Clause (SPDX header), libscala-file MIT (LICENSE.txt and its LICENSE, installed), libxputty 0BSD
with xdgmime AFL-2.0 OR LGPL-2.0-or-later, and libxputty embeds Roboto Condensed (Apache-2.0,
xputty/resources/LICENSE.txt, installed) into the UI. Fluida.ttl's doap:license says ISC, which matches none of the
files; the files are what is recorded.

## Build choices

- `make SSE_CFLAGS= STRIP=true INSTALL_DIR=/usr/lib/lv2`: Fluida/Makefile adds -msse3 -mfpmath=sse -mfxsr from
  /proc/cpuinfo (the build machine); empty, our CFLAGS decide (-march=x86-64). STRIP=true leaves stripping to the
  packager; INSTALL_DIR because the Makefile picks /usr/lib/lv2 only when `whoami` says root.
- libxputty embeds its PNG images and its fonts with `xxd -i` (hostdep vim-xxd, found with `which`), so no
  `ld -r -b binary` (which lld cannot do) is needed.
- No source change. Checked with clang++ -fsyntax-only (c++11, libc++, musl) against the repository's fluidsynth, lv2
  and cairo headers: fluida.cpp, XSynth.cpp and libscala-file compile; libxputty's C compiles apart from the image and
  font header the build generates.

## Add-on

files/org.fenriros.lv2.Fluida.metainfo.xml extends ardour9, carla, lmms and org.zrythm.Zrythm (not Audacity: it is an
instrument), keywords soundfont, sf2, piano, GM.

## History (newest first)

- 0.9.6 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
