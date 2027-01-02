# vamp-plugin-tipic

Tipic (Timbre-Invariant Pitch Chroma; Chris Cannam, Queen Mary University of London, after Müller and Ewert's Chroma
Toolbox): a Vamp plugin with pitch and chroma features that change little with timbre and vibrato: an 88-band pitch
filterbank (MIDI 21 to 108), chroma, log-compressed chroma (CLP), CENS and CRP, each also smoothed. For harmony
analysis and matching recordings of the same piece played on different instruments.

Release v1.0 (2017-06-20, the only tag; GitHub cannam/tipic, from the retired code.soundsoftware.ac.uk).

qm-dsp: Tipic 1.0's .hgsubstate pins qm-dsp at Mercurial f11ec822, set by Tipic commit 92bcb10e ("update qm-dsp",
2017-03-14 13:42:05), 75 s after c4dm/qm-dsp commit 4d15479d (13:40:50), the last qm-dsp commit before it. That commit's
archive is the second source, linked in as qm-dsp/. qm-dsp has kissfft in its own tree by then (ext/kissfft).

Build: upstream's Makefile.linux and Makefile.inc, no file edited. `LIBS` given to make is the system's
libvamp-sdk.a (linked statically; the file's is a built SDK tree in ../vamp-plugin-sdk). Only `tipic.so` is made:
libtipic.a, the default target's other half, has no install rule, no installed headers and no user. The files'
`-O3 -ffast-math -msse -msse2 -mfpmath=sse` are x86-64's baseline; their `-Werror` is upstream's and compiled
cleanly with the workstation's clang (a newer clang with new warnings would fail here; then drop it with CFLAGS on
make's command line). No check step: Makefile.inc lists src/test-*.cpp, which the release does not contain.

Licence: GPL-2.0-or-later (COPYING, README). qm-dsp is GPL-2.0-or-later with exceptions (README.txt, installed as
README.qm-dsp.txt); of those, only kissfft (BSD-3-Clause, COPYING.kissfft) is compiled in: Tipic uses qm-dsp's
filter, DCT, FFT, resampler, window and maths files, not Polyfit.h or pca.c (the two whose terms vamp-plugin-qm's
NOTES discuss).

An AppStream add-on extends `sonic-visualiser` only: every output has 12 or 88 bins, which Audacity 3 skips.

Tests (test.toml): the chroma of a C major chord is C E G, its pitch features MIDI 60 64 67. Run against a plugin
built on the workstation with the recipe's commands (clang, libc++, musl, the Vamp SDK from repo/). The package
itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
