# zita-alsa-pcmi

Fons Adriaensen's small C++ library that opens an ALSA PCM device in memory-mapped mode and gives the application its
samples as floats (class `Alsa_pcmi`): the ALSA back end of aeolus (and of jaaa, japa, zita-ajbridge). A plain
Makefile, no pkg-config file: programs link `-lzita-alsa-pcmi` and include `zita-alsa-pcmi.h`.
The tarball's two example programs are packaged too: `alsa_delay` (round-trip latency of a card, like jack_delay)
and `alsa_loopback` (copies the first two capture channels to playback).

Licence: GPL-3.0-or-later (every source file's header; COPYING is the GPL-3 text).

## Decisions

- Makefile changes (in the recipe, each with its check), the same as clthreads' and clxclient's: no `-march=native`,
  no `ldconfig` at install, and the `libzita-alsa-pcmi.so.0` SONAME link the install forgets. `LIBDIR=/usr/lib` (the
  default is lib64 on x86_64). The static library is made from the same object with `llvm-ar`.
- The apps are built against the library in `source/` (a development link made there, `-I`/`-L` through the
  environment); their install target runs `install -d $(BINDIR)` without DESTDIR, so the recipe installs them.
- The library uses only mmap access (`SND_PCM_ACCESS_MMAP_*`), as upstream intends for `hw:` devices. Whether
  PipeWire's ALSA `default` device accepts mmap access through alsa-lib's ioplug was not checked (matters for
  `aeolus -A`, whose device is `default`; Aeolus uses JACK unless told otherwise).
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on the library and both apps against the repository's
  alsa-lib headers.

## History (newest first)

- 0.6.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
