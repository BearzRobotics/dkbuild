# vamp-plugin-qm

QM Vamp Plugins (Centre for Digital Music, Queen Mary University of London): one library with thirteen plugins: key
detector, tonal change, tempo and beat tracker, bar and beat tracker, note onset detector, chromagram, constant-Q
spectrogram, adaptive spectrogram, MFCC, segmenter (song structure), similarity, discrete wavelet transform and
polyphonic note transcription. The standard analysis set of Sonic Visualiser (key and beats under a vocal line,
chromagram for harmony, segment boundaries for verse and chorus).

Release qm-vamp-plugins-v1.8.0 (2020-01-27, the latest tag; GitHub c4dm/qm-vamp-plugins). It needs qm-dsp, which its
`repoint-lock.json` pins to commit 4d2a4a4e0c2dd0ddf07bf9d2a224ded912712714; that commit is exactly qm-dsp's tag
`qm-vamp-plugins-v1.8.0` (checked with the GitHub API), so the tag's archive is the second source. Not the packaged
qm-dsp 1.7.1 that Debian builds against: the plugins are meant to be built with the pinned copy, linked statically.

Build (upstream's build/linux/Makefile.linux64 with build/general/Makefile.inc):
- lib/qm-dsp is a symlink to the unpacked second source (repoint's layout).
- The Vamp SDK is the system's: `VAMP_SOURCES=` on make's command line stops the Makefile compiling SDK sources from
  lib/vamp-plugin-sdk, and one sed adds `-lvamp-sdk` to the file's `-Wl,-Bstatic` group so the system's
  libvamp-sdk.a is linked in. `VAMP_SDK_DIR=/usr/include`. Command-line CFLAGS/LDFLAGS are not used: they would pass
  to the qm-dsp sub-make and replace its include paths.
- qm-dsp is made first as its own target: with parallel make the plugin's rule asks for lib/qm-dsp/libqm-dsp.a
  before the sub-make has made it ("No rule to make target", seen in the trial build).
- The files' `-msse -msse2 -mfpmath=sse` are x86-64's baseline; left. qm-dsp's Makefile sets its own CFLAGS (-O3) and
  builds C++ as `-std=c++98`, which libc++ accepted in the trial build.
- No check step: test/regression.sh downloads an Ogg file at run time and needs sonic-annotator.

Trial build on the workstation (clang, libc++, musl, the Vamp SDK from repo/) with exactly these commands: built with
`-z defs`, 13 plugins listed; dktest's tests passed there (a G major chord → "G major"; a click every 0.5 s → 120 bpm,
and C major for a C chord). The package itself is not built.

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3` (Audacity 4 hosts no Vamp plugins).
Not `tony` (it loads plugins only from its own directory and uses only pYIN).

## Licence decision (2027-01-01, the maintainer)

The plugins' own files are GPL-2.0-or-later (COPYING, file headers; Transcription.h and g2cstubs.c have no header
and fall under the README's GPL statement). qm-dsp's README: GPL-2.0-or-later, "with the following exceptions":
ext/kissfft (BSD-3-Clause, compiled in; COPYING installed), maths/pca/pca.c, maths/Polyfit.h and
thread/BlockAllocator.h (MIT; not used by any compiled file). The bundled netlib clapack/cblas routines are reference
code. Two files compiled into the plugin have unclear terms:

- maths/Polyfit.h (least-squares fit; used by dsp/onsets/PeakPicking.cpp, so by the onset, beat and tempo plugins):
  the file has no licence text, only "Copyright David J Taylor, Edinburgh and others", from Pascal code in a 1981
  Sybex book. qm-dsp's README says it is from the JEDI Math Library "under the Mozilla Public License" (MPL-1.1
  would not be GPL-compatible in one binary).
- maths/pca/pca.c (PCA; used by the segmenter): F. Murtagh 1989, from StatLib; the file has no licence, and the
  README says "used with permission".

Debian ships qm-dsp in main; its debian/copyright lists both files under `Files: *`, GPL-2+, and Fedora ships
qm-dsp too. The maintainer accepted Debian's reading and asked for the package (2027-01-01), so the licence field
is GPL-2.0-or-later AND BSD-3-Clause (kissfft). qm-dsp's README, with the list of exceptions, is installed in
/usr/share/licenses/vamp-plugin-qm.

## History (newest first)

- 1.8.0 r1 (2027-01-01, the user: every plugin for the audio apps; licence accepted by the maintainer): written. Not
  built.
