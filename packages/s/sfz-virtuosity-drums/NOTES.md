# sfz-virtuosity-drums

Virtuosity Drums (Versilian Studios and Karoryfer Lecolds, the 2021 KVR Developer Challenge entry): the jazz "house
kit" of Virtuosity Musical Instruments in Boston played by Austin McMahon, with every essential stick articulation
(snare and toms recorded "wave" style, up to 36 dynamic levels; cymbals with 4 round robins), six microphone sets
(kick, snare, overheads, mid ribbon, room, vintage "lofi") and hand percussion (congas, bongos, shakers, triangle,
woodblocks and more). Eight programs in Programs/ (01-basic-kit, 02-full-kit, and one per microphone), with
alternative keymaps for a hi-hat pedal (CC 4); 4858 samples (FLAC and WAV). 1.23 GB downloaded, 1.49 GB installed:
the largest of the sfz-* packages bar sfz-vsco2-ce. Played by the sfizz plugin (sfizz-ui) in Ardour, Carla,
Qtractor, LMMS or Element, by `sfizz_jack` (sfizz) and liquidsfz; the controls are labelled (label_ccN) for
sfizz's editor.

Installed in /usr/share/sfz/virtuosity-drums/ (one directory per instrument under /usr/share/sfz, as
sfz-cowsynth), keeping upstream's layout: the programs include Programs/keymaps and Programs/mappings files that
name samples as `../Samples/...`, relative to Programs/. GUI/ and `Virtuosity Drums.bank.xml` are for Plogue's
sforzando (not needed by sfizz), kept so the directory is upstream's. The manual, the keymap chart (PDFs) and
upstream's change notes go to /usr/share/doc/sfz-virtuosity-drums. The install moves the samples rather than
copying them, to keep the build's disk use down.

## Version

GitHub release v0.925 (2026-04-21), not marked as a pre-release; asset Virtuosity_Drums_v0.925.zip. Upstream's
notes.txt calls every version "Beta" (0.900 to 0.925); there is no version without that word, and the GitHub
release is the project's release, so it is packaged as one (cf. docs/audio-plugins.md's row). 0.925's notes
include "Case sensitivity fix for Linux users"; every sample the mappings name was checked against the zip's
entries, case and all (all 4858 are named, none is missing).

## Source

github.com/sfzinstruments/virtuosity_drums, release v0.925, Virtuosity_Drums_v0.925.zip (pinned sha256, hashed
while streaming; 1.23 GB). The zip has no top directory: dkbuild unpacks it into /build, where the install starts.

## Licence

CC0-1.0: the zip's LICENSE is the CC0 1.0 Universal legal code (the repository's licence is CC0-1.0 too). The
recipe checks the file's title line.

## AppStream

files/org.fenriros.sfz.VirtuosityDrums.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor, lmms
and element (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, drums, drum kit, percussion.

## History (newest first)

- 0.925 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
