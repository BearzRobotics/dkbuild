# soundfont-fluid

Fluid (R3) by Frank Wen: the classic General MIDI soundfont, FluidR3_GM.sf2 (about 140 MB), and its small Roland GS
companion FluidR3_GS.sf2 (3 MB). MIT. Installed in `/usr/share/soundfonts`, as Debian's fluid-soundfont-gm/-gs and
Arch's soundfont-fluid do; FenrirOS's musescore scans that folder too.

Source: the upstream site is gone; Debian's orig tarball (fluid-soundfont 3.1, the version Debian and Arch ship) is
the reference copy.

`/usr/share/soundfonts/default.sf2` -> `FluidR3_GM.sf2` (since r2): the path fluidsynth is built with as its
DEFAULT_SOUNDFONT (`fluidsynth` with no soundfont argument loads it) and the soundfont Qsynth's system-wide settings
load (qsynth/NOTES.md), so MIDI programs (Rosegarden through Qsynth) make sound with no configuration. FluidR3 GM
because it is a complete General MIDI set (Rosegarden's default studio is a General MIDI device) under MIT. The link
is a plain file of this package, not an alternative: no other soundfont-* package ships `default.sf2` (generaluser-gs,
musescore-general, salamander-grand-piano, upright-piano-kw install only their own file names), so nothing conflicts;
a new soundfont package must not ship it either. Users choose another soundfont in Qsynth's Setup (kept in their own
settings) or on the `fluidsynth` command line; the link is not for them to edit.

## History (newest first)

- 3.1 r2 (2027-01-01, the user: Qsynth with a default soundfont): `default.sf2` link to FluidR3_GM.sf2, fluidsynth's
  and Qsynth's default soundfont. Not built.
- 3.1 r1 (2026-12-29, the user asked for soundfonts for MuseScore): first recipe, with an AppStream add-on file
  (org.fenriros.soundfont.FluidR3, extends org.musescore.MuseScore) so a software centre can offer it on MuseScore's page. Not built.
