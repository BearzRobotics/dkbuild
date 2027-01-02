# vamp-plugin-constant-q

Constant-Q Library (Chris Cannam, Centre for Digital Music, Queen Mary University of London; the method of
Schörkhuber and Klapuri, SMC 2010): a C++ constant-Q transform and the Vamp plugin library `cqvamp` built on it, with
three plugins:

- Constant-Q Spectrogram (`cqvamp`): a magnitude spectrogram whose bins are spaced by musical pitch, the range given
  in Hz (default 110 to 14700 Hz, 36 bins an octave).
- Constant-Q Spectrogram (MIDI pitch range) (`cqvampmidi`): the same with the range as MIDI notes (default 36 to 96).
- CQ Chromagram (`cqchromavamp`): the spectrogram folded into one octave, 36 bins from C.

Release v1.1 (2015-09-08, the latest tag; GitHub cannam/constant-q-cpp, mirrored from the retired
code.soundsoftware.ac.uk). Built with upstream's Makefile.linux and Makefile.inc; no file is edited. `LIBS` given to
make is the system's libvamp-sdk.a (linked statically, as Vamp plugins carry the SDK) instead of a built SDK tree in
../vamp-plugin-sdk; the headers come from /usr/include. The files' `-O3 -ffast-math -msse -msse2 -mfpmath=sse` are
x86-64's baseline.

The library itself (libcq.a and the headers in cq/) is not installed: upstream has no install rule or shared library,
no other recipe uses it, and Silvet, the one program built on it here, needs its internal headers too
(src/dsp/Resampler.h), so vamp-plugin-silvet compiles its own copy from the same tarball. A -devel package would be
a layout of our own; to be written when something asks for it.

The check step builds and runs the seven Boost unit tests (boost-devel; shared boost_unit_test_framework). Upstream's
`test` target also builds test/processfile (libsndfile) for test/test-inverse.sh, a bash script (`==` in `[ ]`);
left out.

Licence: MIT (COPYING; the X11 form with the "names of the Centre for Digital Music ... shall not be used in
advertising" clause), and BSD-3-Clause for the compiled-in kissfft (src/ext/kissfft/COPYING, installed as
COPYING.kissfft).

An AppStream add-on extends `sonic-visualiser` only. Audacity 3 lists only outputs with at most one bin (its
LoadVamp.cpp skips OneSamplePerStep outputs and outputs with more than one bin), and these three are grids of 36 to
216 bins, so the plugins would not appear there. Not `tony` (it loads only its own plugins).

Tests (test.toml): the chromagram names a C, an E and an A sine correctly; the MIDI-range spectrogram puts 440 Hz at
MIDI 69. Both ran against a plugin built on the workstation with the recipe's commands (clang, libc++, musl, the Vamp
SDK from repo/); the seven unit tests passed there too. The package itself is not built.

## History (newest first)

- 1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
