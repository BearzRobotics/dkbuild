# sonic-annotator

Sonic Annotator (Centre for Digital Music, QMUL: Mark Levy, Chris Cannam, Chris Sutton): a command-line program that
runs Vamp analysis plugins over audio files and writes the features as CSV, RDF/Turtle, JAMS, Audacity-style label
files (lab) or MIDI, with optional summaries (mean, median, ...). The batch counterpart of Sonic Visualiser: every
Vamp plugin pack in the tree (pyin, aubio, nnls-chroma, cepstral-pitchtracker, expressive-means, match, rubberband,
the SDK examples) can be run on a folder of recordings, e.g. a singer's takes:
`sonic-annotator -d vamp:pyin:pyin:notes -w csv *.wav`. `sonic-annotator -l` lists the transform ids.

Release 1.7 (2025-05-27; Qt 6 and the current Sonic Visualiser libraries). Source: the release asset, which carries
svcore, bqvec, bqfft, bqresample, bqaudiostream, bqthingfactory, dataquay, piper-vamp-cpp, checker and a Vamp SDK
copy; the git tag fetches those with repoint. meson.build uses the system vamp-hostsdk (pkg-config, >= 2.10) when
present, so the copy is not compiled. svcore here is within a few files of sonic-visualiser 5.2.3's. All Linux
dependencies in meson.build are required ones: Qt 6 (Core, Xml, Network, Test), bzip2, fftw3, sndfile, samplerate,
sord, serd, oggz, fishsound, mad, id3tag, opusfile; all are in the tree. No CPU flags in meson.build. musl: a grep for
glibc-only APIs found only an Apple-guarded <sys/sysctl.h>. Not compiled on the workstation (no Qt 6 development
files there).

No audio input or output: it reads files only, so the default-device question does not arise. It creates a
QCoreApplication, so no display is needed. The desktop file upstream ships has NoDisplay=true and is not installed by
meson; not installed here either (a command-line tool). No AppStream metainfo upstream.

Tests: the check step runs svcore's QtTest suites, as sonic-visualiser's recipe does. Upstream's tests/test.sh is not
run: it is bash, and it needs vamp-test-plugin (not packaged) and its support programs. dktest (test.toml): version,
the example plugins' transforms listed, and the mean spectral centroid of a 440 Hz sine (vamp-simple-host gives
455.6 Hz for the same plugin and input on the workstation; the test accepts 400 to 480).

Licence: GPL-2.0-or-later (COPYING; svcore likewise). Bundled helpers are permissive (bq* libraries, dataquay,
piper-vamp-cpp, checker: MIT/BSD-style).

## History (newest first)

- 1.7 r1 (2027-01-01, the user: every plugin for the audio apps; a batch host to test Vamp plugins): written. Not built.
