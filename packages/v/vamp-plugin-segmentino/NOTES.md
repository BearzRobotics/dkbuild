# vamp-plugin-segmentino

Segmentino (Matthias Mauch's method; plugin by Massimiliano Zanoni, Matthias Mauch and Chris Cannam, Queen Mary
University of London): a Vamp plugin that finds the structure of a song. It tracks the beats (qm-dsp's tempo and
downbeat trackers), computes a beat-synchronous chromagram (NNLS Chroma's code), compares every stretch of beats with
every other and labels repeated sections A, B, C... and unrepeated ones N1, N2... (verse, chorus, bridge). Upstream:
made for "classic rock"; it expects a steady beat and sections that repeat their harmony with the same length in
beats (at least 28 beats).

Release v1.0 (2013-12-06, the latest tag; GitHub c4dm/segmentino, from the retired code.soundsoftware.ac.uk).

## Subrepositories

Segmentino 1.0's .hgsubstate pins Mercurial subrepositories of vamp-plugin-sdk (the system's SDK is used instead),
qm-dsp and nnls-chroma. Matched to the git conversions by time, as Silvet's were:
- nnls-chroma Mercurial 01445582, set by Segmentino 1b71e903 (2013-12-03 10:04:22): c4dm/nnls-chroma 7f38bf16
  (10:01:41, "Add CITATION file ..."), the last commit before it.
- qm-dsp Mercurial a2b3fd07, set by Segmentino d2e6d826 (10:19:04): c4dm/qm-dsp 788329ce (10:16:49). The pin
  before it, fe7552b4 (set 10:04:22), matches qm-dsp 932a143b (10:02:46, "... (for Segmentino)") the same way.
- qm-dsp itself had kissfft as a Mercurial subrepository then (ext/kissfft, pinned 2013-10-15, unchanged until qm-dsp
  52540f72 copied it into its tree in 2015). That copy's compiled files (kiss_fft.c/.h, _kiss_fft_guts.h,
  tools/kiss_fftr.c/.h) have the same git blobs as kissfft's v130 release (1.3.0, 2012-07-18; only the unused C++
  kissfft.hh and .hgtags differ), so the v130 tarball is the third source, linked in as qm-dsp/ext/kissfft.
- Armadillo 3.900.4 comes inside Segmentino's tarball, headers only, configured without LAPACK and BLAS (upstream's
  choice: Segmentino uses its matrices, conv, cor and sort, nothing that needs LAPACK). Armadillo is not packaged in
  FenrirOS, and the code is written against 3.900's API.

## Build

Upstream's Makefile.linux and Makefile.inc. Makefile.inc compiles the SDK subrepository's PluginAdapter.cpp and
RealTime.cpp into the plugin: `SOURCES` given to make is the file's list without those two, and `LDFLAGS` is
Makefile.linux's with `-z defs` and the system's libvamp-sdk.a linked statically. boost-devel: nnls-chroma's
chromamethods.cpp includes boost/tokenizer.hpp and boost/iostreams headers (headers only). The file's `-O3
-ftree-vectorize` stay (no CPU flags).

patches/mergenulls-erase.patch: `mergenulls()` ends with `parts.erase(parts.end())`, which is undefined
behaviour. libstdc++ happened to drop the last element; with libc++ the plugin crashed with SIGSEGV after the
analysis of the first test song in the trial run (the song had unrepeated stretches, the "-" part that mergenulls
splits into N1, N2...). Upstream fixed it after the release, in commit 53142a6b (2019-01-24: "Fix invalid call to
parts.erase(parts.end()), which can crash and never does anything good"): erase the part being replaced
(`parts.begin() + iPart`) and stop the loop. The patch is that change without the commit's commented-out debugging
blocks; `setup` checks it applied.

## Licences

Segmentino's own code: AGPL-3.0-or-later (COPYING, Segmentino.cpp's header; segmentino/COPYING is a GPL-2 text left
over from the qm-vamp-plugins code it started from). Compiled in: nnls-chroma's chromamethods.cpp and nnls.c
(GPL-2.0-or-later, COPYING.nnls-chroma), qm-dsp (GPL-2.0-or-later with the exceptions in README.qm-dsp.txt),
kissfft (BSD-3-Clause), Armadillo's headers (MPL-2.0, LICENSE.armadillo; no "Incompatible With Secondary Licenses"
notice, so it combines with the GPL). GPL-2.0-or-later code combines with AGPL-3.0 under GPL-3.0's section 13.

qm-dsp's dsp/onsets/PeakPicking.cpp is compiled in and uses maths/Polyfit.h, the file whose terms vamp-plugin-qm's
NOTES.md discusses (no licence text; the README mentions the JEDI Math Library's MPL). The maintainer accepted
Debian's reading for vamp-plugin-qm (2027-01-01); the same file is here.

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3`: the segmentation output is one
labelled value per segment, which Audacity 3 turns into a label track (Analyze menu). Not `tony`.

Test (test.toml): a generated song of 16-second sections A B A C A (four chords each over a 120 bpm click) comes
out as "A N1 A N2 A". Run against a plugin built on the workstation with the recipe's commands and the patch (clang,
libc++, musl, the Vamp SDK from repo/); about 6 s. Without the patch the plugin crashed on a similar song. The
package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
