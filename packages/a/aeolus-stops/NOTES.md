# aeolus-stops

The stops directory of Fons Adriaensen's Aeolus organ synthesizer (package aeolus), released separately as
stops-0.4.0 (2022-05-04, with Aeolus 0.10.x). Aeolus itself defines no instrument: it reads this directory at start.
Installed as `/usr/share/aeolus/stops` (Debian's path too), the path aeolus is built to use:

- 49 `*.ae0` files: the additive-synthesis parameters of one rank of pipes each (binary; edited only through Aeolus's
  own synthesis editor);
- `Aeolus`, `Aeolus1`, `Aeolus2`: instrument definitions (the layout of manuals, divisions, stops, tremulants) with
  their `presets` (registrations and the MIDI channel setup). `Aeolus` is the default (`-I` picks another);
- `waves/`, empty: Aeolus computes a wavetable for every pipe at start (the stop buttons flash meanwhile) and can save
  them only where this directory is writable, so a system-wide install computes them at every start. A user who wants
  them saved, or wants to voice the stops, copies the directory to their home and starts `aeolus -S ~/stops`.

The recipe is data only (`!check`, `!strip`), like the other data packs. `install -m644`: three `.ae0` files are
0600 in the tarball. Its name is `aeolus-stops` rather than upstream's `stops`, which says nothing.

## Licence

The tarball carries no licence file and the `.ae0` files no header. Debian ships it (source package `stops`, main) as
GPL-2+ by Fons Adriaensen; the recipe records that reading (GPL-2.0-or-later). No licence file to install.

## History (newest first)

- 0.4.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02: the licence follows Debian's stops package in main (GPL-2.0-or-later); the tarball has none.
