# vamp-plugin-nnls-chroma

NNLS Chroma (Matthias Mauch, Centre for Digital Music, QMUL): one Vamp library with three plugins:

- NNLS Chroma: log-frequency spectrum, semitone spectrum (approximate note transcription by non-negative least
  squares), chromagram and bass chromagram.
- Chordino: chord names over time (C, Am, G7, ...; N for none) with a harmonic-change curve; chords for singing or
  playing along. In Sonic Visualiser: Transform > Analysis by Plugin Name > Chordino > Chord Estimate.
- Tuning: the reference pitch of a recording (A = 440 Hz or off it), global and local.

Release v1.1 (2015-10, the latest tag; GitHub c4dm/nnls-chroma, mirrored from the retired code.soundsoftware.ac.uk).
Built with upstream's Makefile.linux; its variables are overridden on make's command line (no file edited): the system
Vamp SDK's headers, and its libvamp-sdk.a linked statically into the plugin, as for vamp-plugin-pyin. boost-devel:
chromamethods.cpp uses boost/tokenizer.hpp (headers only). The Makefile's -O3 -ftree-vectorize -ffast-math stay (no
-march). Installed in /usr/lib/vamp with its .cat and .n3.

Chordino reads an optional user chord dictionary, `chord.dict`, from the Vamp path; without one it uses the built-in
dictionary. `chord.dictold` in the tarball is an old example, not installed. `chordextract.cpp` (a command-line
chord extractor with libsndfile) is not built by upstream's Makefile and is not packaged; sonic-annotator or
vamp-simple-host run Chordino from the command line.

Licence: GPL-2.0-or-later (COPYING; file headers "either version 2 ... or any later version"). nnls.c is an f2c-style
translation of Lawson and Hanson's NNLS from netlib (nnls.f beside it, the same code SciPy shipped for years); no
other terms in the tree.

An AppStream add-on (files/org.fenriros.vamp.nnls-chroma.metainfo.xml) extends `sonic-visualiser` and
`org.audacityteam.Audacity3` (Audacity 3 hosts Vamp plugins; Audacity 4 does not). Not `tony`: Tony loads plugins only
from its own directory (/usr/lib/tony, or TONY_VAMP_PATH; main/main.cpp setupTonyVampPath) and uses only pYIN, so
an add-on there would be offered where it does nothing.

Tests (test.toml): Chordino names a generated C major chord then A minor; Tuning finds 440 Hz. Both were run against a
plugin compiled on the workstation with the same flags (clang, libc++, musl) before writing them; the package itself
is not built.

## History (newest first)

- 1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
