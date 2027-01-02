# vamp-plugin-onsetsds

OnsetsDS (Dan Stowell's real-time onset detection library, 2007) as a Vamp plugin (Chris Cannam, 2008): marks where
notes and drum hits start. Seven detection functions (power, magnitude sum, complex, rectified complex (default),
phase, weighted phase, modified Kullback-Liebler), a threshold and a median span.

Release 0.2 (2008-07-09, the latest; only on SourceForge, project "vamp", vamp-onsetsds-plugin/0.2; unmaintained).
The tarball carries OnsetsDS itself in onsetsds/; only onsetsds.c is compiled (onsetsdshelpers.c is for standalone
programs with libsndfile and FFTW and is not used by the plugin).

Build: upstream's Makefile, with two edits in `setup` (each with a comment and a check there):
- The link line names `g++` (FenrirOS has clang only) and leaves out the build's LDFLAGS: `$(CXX) $(LDFLAGS)`.
- onsetsds.c's phase-deviation detection functions (types 4 and 5, not the default) compute
  `phase - other[tbpointer++] - other[tbpointer++]`: two unsequenced increments of one variable, undefined
  behaviour in C (clang warns -Wunsequenced). Replaced by reading other[tbpointer] and other[tbpointer + 1] and
  stepping past both, which is what the comment above it describes ("curval - yesterval - yesterfirstdiff").
The Makefile's CXXFLAGS (`-I../vamp-plugin-sdk -O3 -Wall`) and the build's CFLAGS have no -fPIC, which a shared
object on x86-64 needs: given to make as the build's flags with -fPIC. The link's `-Wl,-Bstatic -lvamp-sdk` takes the
system's libvamp-sdk.a. No version script: the plugin exports all its symbols, as upstream's build does.

No .n3 file in the release (only vamp-onsetsds.cat).

Licence: GPL-2.0-or-later (COPYING, onsetsds/COPYING, file headers).

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3`: the onsets output is a list of
instants, which Audacity 3 makes a label track. Not `tony`.

Test (test.toml): clicks every half second from 0.5 s to 2.5 s give onsets at 0.5, 1.0, 1.5, 2.0 and 2.5 s. Run
against a plugin built on the workstation with the recipe's commands and edits (clang, libc++, musl, the Vamp SDK from
repo/). The package itself is not built.

## History (newest first)

- 0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
