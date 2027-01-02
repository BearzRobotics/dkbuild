# sound-gambit

sound-gambit (Robin Gareus, x42): "the queen's limiter", a look-ahead digital peak limiter for audio files, meant for
the last step of mastering. Digital-peak or true-peak (oversampled) threshold, input gain, auto-gain relative to the
peak, release time; reads and writes anything libsndfile does (`-` for standard input/output). The algorithm is
Fons Adriaensen's zita-audiotools limiter. A plain Makefile, one program and its man page.

## Source

Release v0.7 (2022-03-20, the latest tag; GitHub x42/sound-gambit). Nothing is downloaded at build time.

## Decisions

- **VERSION=0.7** on the make line: the Makefile asks `git describe`, which a tarball cannot answer; its fallback is
  the same string, so this only makes it explicit.
- **CXXFLAGS**: the build's own (`-O2 -march=x86-64`) replace the Makefile's default `-Wall -O3 -ffast-math` (`?=`);
  upstream's README says the Makefile honours CXXFLAGS for packagers. No CPU flags to remove.
- **Man page**: sound-gambit.1 is shipped in the tarball; `make install` installs it (help2man is not needed).
- No desktop file, no AppStream add-on: a command-line program, not a plugin.
- **Tests**: upstream has none (`!check`). test.toml raises a sine by 30 dB and checks that the limited file peaks
  at the -1 dBFS threshold.

## Checked without a build (2027-01-02)

`clang++ -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of the three sources, against libsndfile's headers
from repo/: no errors. Not checked: linking, running.

## Licences

GPL-3.0-or-later (COPYING; the sources say "either version 3 of the License, or (at your option) any later version").

## History (newest first)

- 0.7 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
