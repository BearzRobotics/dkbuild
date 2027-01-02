# vamp-plugin-azi

Azi (Chris Cannam, Queen Mary University of London): a Vamp plugin that draws a "stereo plan": for each moment, how
the energy of a two-channel recording is spread across the stereo image, in 259 bins from one side to the other.
Each frequency of a short-time Fourier transform is placed by the level difference of the two channels. Upstream
calls it experimental; in Sonic Visualiser's colour display it shows how a mix was panned (a mono recording is a line
down the middle, pan-potted sources separate strands).

Release v1.0 (2020-03-06, the only tag; GitHub cannam/azi). Built with upstream's Makefile.linux and Makefile.inc; no
file is edited. `LIBS` given to make is the system's libvamp-sdk.a (linked statically; the file's is a built SDK tree
in ../vamp-plugin-sdk). The file's `-O3 -ffast-math -msse -msse2 -mfpmath=sse` are x86-64's baseline; it links with
`-z defs`.

Direction: the output's bins are named Left (first) to Right (last), but the code (`pos = -pan * width + width`,
with pan -1 for a louder left channel) puts a left-only signal in the last bin and a right-only one in the second. So
the display is mirrored compared with the bin names; upstream's behaviour, left as it is. The test checks the
positions Azi 1.0 gives.

Licence: MIT (COPYING; the X11 form with a name clause).

An AppStream add-on extends `sonic-visualiser` only: the one output is a 259-bin grid, which Audacity 3 skips.

Test (test.toml): a sine on both channels peaks in the middle bin (130 of 259), one on the left only in bin 258, one
on the right only in bin 2. Run against a plugin built on the workstation with the recipe's command (clang, libc++,
musl, the Vamp SDK from repo/). The package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
