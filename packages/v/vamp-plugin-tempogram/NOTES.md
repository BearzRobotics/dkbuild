# vamp-plugin-tempogram

Vamp Tempogram (Carl Bussey, Queen Mary University of London, 2014; after Grosche, Müller and Kurth 2010): a Vamp
plugin that shows local tempo over time: a novelty curve, tempograms by DFT and by autocorrelation (30 to 480 bpm by
default), and a cyclic tempogram that folds tempo octaves together (so 60, 120 and 240 bpm fall in one bin).

Release v1.0 (2014-10-16, the only tag; GitHub c4dm/vamp-tempogram).

Build: upstream's Makefile.linux and Makefile.inc. `PLUGIN_LDFLAGS` given to make is the file's (with `-z defs`
and the version script) with the system's libvamp-sdk.a linked statically instead of ../vamp-plugin-sdk/libvamp-sdk.a,
and the build's LDFLAGS first, where Makefile.inc would have put them. Compile flags: the file's `-Wall -Wextra -g
-fPIC` (upstream left its debug set active; its release line is commented out) followed by the build's CXXFLAGS
(-O2), which Makefile.inc appends. No file is edited.

Tempogram and tempo: the DFT tempogram of a click track peaks at a multiple of the tempo (240 for 120 bpm clicks, in
the trial run), as the method does with sharp onsets; the cyclic tempogram is the octave-free view, and the test uses
it.

Licence: GPL-2.0-or-later (COPYING, file headers).

An AppStream add-on extends `sonic-visualiser` only. The tempograms are grids; Audacity 3 lists the plugin's outputs
as one-bin (their bin counts depend on parameters and are reported before initialisation), but what comes out is not a
label track. Not `tony`.

Test (test.toml): for a 90 bpm click track the cyclic tempogram's peak is at 90 bpm (bin 19 of 30, 91 bpm). Run
against a plugin built on the workstation with the recipe's command (clang, libc++, musl, the Vamp SDK from repo/).
The package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
