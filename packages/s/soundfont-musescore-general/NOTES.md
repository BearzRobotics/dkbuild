# soundfont-musescore-general

MuseScore_General by S. Christian Collins: MuseScore 3's default soundfont (a fuller set than MuseScore 4's MS Basic),
built from FluidR3Mono with many samples replaced. MIT. The sf3 (Ogg Vorbis-compressed, about 40 MB) is packaged, not
the 215 MB sf2: MuseScore and FluidSynth (with libsndfile) read sf3; TiMidity++ does not. Installed as
`/usr/share/soundfonts/MuseScore_General.sf3`; FenrirOS's musescore scans that folder.

Source: MuseScore's own mirror (ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General), whose file names carry no
version; the files are dated 2020-07-10 and the changelog's newest entry is 0.2, which install checks. If upstream
replaces the files, the checksums stop matching and the recipe is updated then. (Debian's
musescore-general-soundfont 0.2.1 is the separate "HQ" sf2 of 490 MB.)

## History (newest first)

- 0.2 r1 (2026-12-29, the user asked for soundfonts for MuseScore): first recipe, with an AppStream add-on file
  (org.fenriros.soundfont.MuseScoreGeneral, extends org.musescore.MuseScore) so a software centre can offer it on MuseScore's page. Not built.
