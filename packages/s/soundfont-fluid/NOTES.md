# soundfont-fluid

Fluid (R3) by Frank Wen: the classic General MIDI soundfont, FluidR3_GM.sf2 (about 140 MB), and its small Roland GS
companion FluidR3_GS.sf2 (3 MB). MIT. Installed in `/usr/share/soundfonts`, as Debian's fluid-soundfont-gm/-gs and
Arch's soundfont-fluid do; FenrirOS's musescore scans that folder too.

Source: the upstream site is gone; Debian's orig tarball (fluid-soundfont 3.1, the version Debian and Arch ship) is
the reference copy. No `default.sf2` link is made: which soundfont is a synth's default is the user's choice.

## History (newest first)

- 3.1 r1 (2026-12-29, the user asked for soundfonts for MuseScore): first recipe, with an AppStream add-on file
  (org.fenriros.soundfont.FluidR3, extends org.musescore.MuseScore) so a software centre can offer it on MuseScore's page. Not built.
