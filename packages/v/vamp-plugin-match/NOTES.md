# vamp-plugin-match

MATCH (Simon Dixon; Vamp plugin by Chris Cannam, Centre for Digital Music, QMUL): aligns two performances of the same
music by dynamic time warping: which moment of recording B corresponds to each moment of recording A, the tempo ratio
and the divergence between them. The plugin takes the two performances as the two channels of its input. Sonic
Visualiser uses it for File > Align File Timelines (load a second take, a cover or the original, and play them in
sync); comparing a singer's take with a reference recording is the voice use.

Release v1.0 (2015-09, the only release tag; GitHub c4dm/match-vamp). Built with upstream's Makefile.linux unchanged:
it appends -fPIC -ffast-math -O3 (no CPU flags) to the build's CXXFLAGS and links the system's libvamp-sdk.a
statically. The check step builds and runs the three Boost unit tests (shared boost_unit_test_framework).

Licence: GPL-2.0-or-later (COPYING and the file headers; the three test files have no header and fall under COPYING).
README asks for credit and says proprietary use needs a commercial licence from QM Innovation: that is the usual
GPL dual-licensing note, not an extra restriction.

An AppStream add-on extends `sonic-visualiser` only: the plugin needs both recordings in one two-channel input,
which is what Sonic Visualiser's alignment gives it; Audacity 3's Analyze menu would run it on one stereo track, which
is not a useful alignment, and Tony does not load it.

dktest test: a tune on the left channel and the same tune half a second later on the right; between 1 and 2 s every
a_b pair is 0.5 s apart. Run against a plugin compiled on the workstation with the same Makefile (clang, libc++,
musl) before writing it. In that run a_b's value was the time half a second earlier, b_a's half a second later: the
direction of the two outputs looks swapped compared with their descriptions (or the channels are taken the other
way round), so the test checks the distance only. The package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
