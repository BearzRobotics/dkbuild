# libsmf

Edward Tomasz Napierała's Standard MIDI File library (C, glib), and `smfsh`, a small shell to inspect and edit
.mid files. Written for DrumGizmo, whose `midifile` input engine (`drumgizmo -i midifile`, playing or rendering a
MIDI file) needs `smf >= 1.2`.

Version: 1.3 (2010-03-21) is the last release on SourceForge; upstream has been quiet since. Debian and others
still ship 1.3.

Licence: BSD-2-Clause (COPYING; the source files carry the same two-clause text).

Build: the tarball's config.sub (2003) and libtool are too old to know musl triplets or clang, so `setup` runs
`autoreconf --force --install` on the unchanged configure.ac/Makefile.am (cf. the comment there). readline is
asked for explicitly (`--with-readline`) so smfsh keeps line editing. Shared and static libraries (libtool's
default). No test suite.

## History (newest first)

- 1.3 r1 (2027-01-01, the user: Ardour plugins, DrumGizmo): written. Not built.
