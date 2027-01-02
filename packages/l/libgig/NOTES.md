# libgig

LinuxSampler's library for Gigasampler/GigaStudio (.gig), DLS, SoundFont 2, KORG and AKAI sample formats, with its
command-line tools (gigdump, gigextract, dlsdump, rifftree, sf2dump, korgdump, akaidump, ...). GPL-2.0-or-later.
Wanted by LMMS's GigPlayer instrument.

Upstream installs its libraries in `/usr/lib/libgig/` (Automake pkglib). musl's loader does not search there and
FenrirOS has no per-library loader path, so the recipe installs them in `/usr/lib` (`pkglibdir=/usr/lib` on make's
command line) and the two pkg-config files say so (sed, checked). Headers stay in `/usr/include/libgig` as upstream
puts them, which the .pc files name.

libuuid (util-linux-devel) is required: configure stops without it (DLS ids).

## History (newest first)

- 4.6.1 r1 (2027-01-01, the user: music apps, for LMMS): written. Not built.
