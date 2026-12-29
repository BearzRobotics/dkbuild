# soundfont-generaluser-gs

GeneralUser GS by S. Christian Collins: a General MIDI and Roland GS soundfont of about 30 MB with a low memory
footprint. MuseScore's own MS Basic is derived from it. Installed as `/usr/share/soundfonts/GeneralUser-GS.sf2`, where
FluidSynth, TiMidity++ and MuseScore (FenrirOS's musescore also scans that folder) find it.

Licence: "GeneralUser GS License v2.0" (`custom`): use without restriction, modification and redistribution allowed
(documentation/LICENSE.txt, installed).

Source: upstream publishes releases as files in its GitHub repository (github.com/mrbumpy409/GeneralUser-GS), with
no tags and no release archives; the author's page links to the same files. The recipe takes the archive of commit
684543d5e5ef (2026-02-23), which carries the 2.0.3 soundfont (commit 97049183643d, "Update SoundFont to v2.0.3") and
two documentation fixes after it. A pinned commit rather than a tag, so said here (AGENTS rule 6); install checks
that the changelog and licence name 2.0.3.

## History (newest first)

- 2.0.3 r1 (2026-12-29, the user asked for soundfonts for MuseScore): first recipe, with an AppStream add-on file
  (org.fenriros.soundfont.GeneralUserGS, extends org.musescore.MuseScore) so a software centre can offer it on MuseScore's page. Not built.
