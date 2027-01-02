# vamp-plugin-silvet

Silvet (Shift-Invariant Latent Variable Transcription; Emmanouil Benetos and Simon Dixon's method, plugin by Chris
Cannam, Queen Mary University of London): a Vamp plugin for polyphonic note transcription. It decomposes a
constant-Q spectrogram into note activations with instrument templates learned from recordings of solo instruments
(piano, guitar, strings, woodwind, horn, tenor sax; compiled in from data/include) and writes the notes out, with
note onsets, a pitch activation matrix and a chromagram as further outputs. Upstream: good (70-85 % of notes) for
solo piano, chamber music and acoustic jazz; poor for pop and rock, no vocal templates, no percussion. In Sonic
Visualiser: Transform > Analysis > Silvet Note Transcription, then export the note layer as MIDI.

Release v1.1 (2015-09-08, the latest tag; GitHub cannam/silvet, from the retired code.soundsoftware.ac.uk). The tag
`v1.1.0.1_win32` is a Windows build fix, not a newer release.

## The three subrepositories

Silvet 1.1 was a Mercurial repository; its .hgsubstate pins three subrepositories, which the GitHub conversion does
not carry. The Makefile expects them as constant-q-cpp/, bqvec/ and flattendynamics/ beside the sources; each is
unpacked as its own source and linked there in `setup`.

- constant-q-cpp: pinned at Mercurial 554d7e86. Silvet's pins of constant-q-cpp always changed seconds after a
  constant-q-cpp commit (e.g. Silvet bc5a4be9 at 13:45:19 after constant-q-cpp ccb2428b at 13:45:07 on 2015-09-07),
  and 554d7e86 came in with Silvet 842d3c87 (2015-09-07 15:24:05), 36 s after constant-q-cpp a23aff57 ("Switch to
  OS/X 10.7 min and libc++"). The next constant-q-cpp commit is v1.1's "Versions, copyrights" (5a8799b3); GitHub's
  compare of the two changes README, vamp/CQVamp.cpp and vamp/CQChromaVamp.cpp only, none of which Silvet builds (it
  makes libcq.a). So the v1.1 release tarball, the same one vamp-plugin-constant-q uses, gives the pinned library.
- bqvec (Mercurial 7a48704e, pinned 2015-04-28): breakfastquay/bqvec's commit then is e66c50d1 (2015-03-05, no
  commit between it and the pin), and Silvet's 2016 commit a657537c ("Bring dependent libraries in to repo",
  replacing the subrepositories by copies) added a bqvec/ whose every file has the same git blob as e66c50d1's.
  Source: the archive of e66c50d1.
- flattendynamics (Mercurial d25a2e91, a small LADSPA-style level flattener Silvet runs before analysis): its
  repository did not survive the soundsoftware shutdown. The pin did not change from 2014-07-23 until a657537c copied
  the directory into Silvet's repository, so that commit's archive (9 MB, the whole Silvet tree of 2016) is the
  fourth source and only its flattendynamics/ is used.

## Build

Upstream's Makefile.linux and Makefile.inc, no file edited. `LIBS` given to make is constant-q-cpp/libcq.a and the
system's libvamp-sdk.a (linked statically; the file's is a built SDK tree in ../vamp-plugin-sdk). constant-q-cpp is
made first: the plugin's rule asks for constant-q-cpp/libcq.a, which only the phony `constant-q-cpp` target's
sub-make makes, and a parallel make looks for it before then. The files' `-O3 -ffast-math -msse -msse2
-mfpmath=sse` are x86-64's baseline. No check step: testdata/ is evaluation material without a runner.

## Licences

GPL-2.0-or-later for Silvet (COPYING, file headers, README). Compiled in: constant-q-cpp (MIT, X11 form with a
name clause, COPYING.constant-q-cpp) and its kissfft (BSD-3-Clause, COPYING.kissfft); bqvec/src (MIT, X11 form,
COPYING.bqvec; its pommier/ zlib-licensed code is not compiled); flattendynamics' bundled ladspa.h (LGPL-2.1-or-later,
the terms in its header; installed beside the other licence files). flattendynamics' own two files carry no licence
text and there is no COPYING in its directory: they are Chris Cannam's code in Silvet's repository, which is
distributed under Silvet's COPYING (GPL); read that way here.

An AppStream add-on extends `sonic-visualiser` only: Audacity 3 skips outputs with more than one bin (LoadVamp.cpp),
and every Silvet output has two or more (the notes output carries frequency and velocity), so Silvet would not
appear in Audacity's Analyze menu. Not `tony`.

Test (test.toml): a melody A3 C4 E4 of harmonic tones is transcribed as A3 C4 E4 (an octave ghost A4 comes out at
velocity 44 and is filtered out). Run against a plugin built on the workstation with the recipe's commands (clang,
libc++, musl, the Vamp SDK from repo/); about 4 s. The package itself is not built.

## History (newest first)

- 1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
