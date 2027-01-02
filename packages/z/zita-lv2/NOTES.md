# zita-lv2

Fons Adriaensen's first LV2 plugins, each with its own X11 GUI (cairo, on his static zita-lv2x11 library):

- **zita-at2**: autotuner for voice, the successor of the JACK program zita-at1, which also preserves formants while
  it changes the pitch; auto (nearest enabled note) or MIDI-driven retuning, speed, bias, modulation, static pitch
  and formant shift (`http://kokkinizita.linuxaudio.org/linuxaudio/lv2/zita-at2`, mono).
- **zita-eq1**: parametric equaliser with a high-pass filter, 1, 2 and 4 channels (`.../zita-eq1`, `#2ch`, `#4ch`).
- **zita-dpl1**: look-ahead digital peak limiter, 1, 2 and 4 channels (`.../zita-dpl1`, `#2ch`, `#4ch`); the same
  limiter as the JACK program zita-dpl1.

Installed as /usr/lib/lv2/zita-at2.lv2, zita-eq1.lv2 and zita-dpl1.lv2. Upstream README: tested in Ardour, Reaper
and Carla; `ZITA_X11SCALE=2` scales the GUIs for HiDPI screens. jalv.patch in the tarball is a patch for jalv 1.10
(output control ports), not for these plugins: not applied here.

Licence: GPL-3.0-or-later (every source file's header; COPYING in zita-lv2x11/ is the GPL-3 text).

## Source: a snapshot

A snapshot, not a release: opted in by the maintainer (2027-01-01, all snapshot-only plugins of
docs/audio-plugins.md). Upstream publishes only `zita-lv2-source.tar.xz`, with no version number, and replaces it
in place when something changes. The one pinned here was served with Last-Modified 2026-11-18 (its newest file is
dated 2026-11-16), hence version `0_p20261118` (not `_git`: it is not a git tree). **A later fetch may fail the
checksum** once upstream replaces the file: then download it again, check what changed, and update the version
(the new date), the sha256 and this note. The old file is not kept upstream.

## Decisions

- Built without the top-level Makefiles (they run `cd dsp; make` and install into `$HOME/.lv2`): the library, then
  each plugin's dsp/ and gui/ with %make, and the bundles laid out as their install target does.
- zita-lv2x11's Makefile adds `-march=x86-64`: removed (our CXXFLAGS carry the target's -march).
- zita-eq1's GUI Makefile sets `CXXFLAGS ?=`, so our CXXFLAGS from the environment replaced its -fPIC and
  -fvisibility=hidden: made `+=` as in the other five Makefiles.
- zita-eq1's GUI uses exit/getenv/atof without <stdlib.h> (found with `clang++ -fsyntax-only`; libc++ and musl do not
  include it through <stdio.h>): added after <stdio.h> in the two files.
- `clang++ -fsyntax-only -march=x86-64` then passes on every source file against the repository's lv2, cairo, X11,
  fontconfig, freetype and fftw headers. Not built.
- AppStream add-on files/org.fenriros.lv2.zita.metainfo.xml: on the pages of Ardour, Carla, LMMS, Gjallar,
  Audacity 4 and Audacity 3 (`org.audacityteam.Audacity3`, package audacity3; both load LV2 effects), with search
  words (voice, autotune, formant, equalizer, limiter, ...).

## History (newest first)

- 0_p20261118 r1 (2027-01-01, the user: every plugin for the audio apps; a snapshot opted in by the maintainer):
  written. Not built.
