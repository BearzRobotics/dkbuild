# vamp-plugin-cepstral-pitchtracker

Cepstral Pitch Tracker (Chris Cannam, 2012): a Vamp plugin that estimates f0 from the cepstrum of each frame and groups
the estimates into note hypotheses; outputs "f0" (pitch track) and "notes". Upstream describes it as "probably most
suited to tracking singing pitch". It is the "chp" plugin that Tony carries in its own directory; this package puts
it in /usr/lib/vamp for Sonic Visualiser, Audacity 3, sonic-annotator and vamp-simple-host.

Release v1.0 (2012-12, the only release tag; GitHub cannam/cepstral-pitchtracker, mirrored from the retired
code.soundsoftware.ac.uk). Built with upstream's Makefile.linux64 with CXXFLAGS and LDFLAGS given on make's command
line (why: comment in package.toml); no file is edited. The Vamp SDK is the system's, libvamp-sdk.a linked statically.
The check step builds and runs the six Boost unit tests (boost-devel; they link the shared
libboost_unit_test_framework, BOOST_TEST_DYN_LINK).

Licence: MIT (the text is in README and in every source file's header; no COPYING file, so README goes to
/usr/share/licenses).

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3` (Audacity 4 hosts no Vamp plugins).
Not `tony`: Tony loads plugins only from its own directory and already has this plugin there.

The dktest test (a three-note melody → MIDI notes 57 60 64) was run against a plugin compiled on the workstation with
the same make command (clang, libc++, musl): output 221.4, 262.1 and 330.3 Hz. The unit tests linked there but could
not run (the workstation lacks the ICU that boost's shared library needs). The package is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
