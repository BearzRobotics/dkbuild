# sfz-osiris-piano

Osiris Piano (Versilian Studios and Karoryfer Lecolds, the 2026 KVR Developer Challenge entry): a worn Yamaha C2
grand recorded at half-stick with the soft pedal down at low dynamics, a quiet piano. Separate sets for sustain pedal
up and down, two velocity layers sampled on the white keys, three mixable stereo microphone positions (inside, edge,
outside, CC 100-102), each set also in an un-noise-reduced version ("Shu", CC 70); half-pedalling on CC 64. Two
programs, Programs/01-natural.sfz and Programs/02-warm.sfz, over 1242 FLAC samples. 459 MB downloaded, 490 MB
installed. Played by the sfizz plugin (sfizz-ui) in Ardour, Carla, Qtractor, LMMS or Element, by `sfizz_jack`
(sfizz) and liquidsfz; the controls are labelled (label_ccN) for sfizz's editor.

Installed in /usr/share/sfz/osiris-piano/ (one directory per instrument under /usr/share/sfz, as sfz-cowsynth),
keeping upstream's layout: the programs include Programs/modules/mappings*/ files that name samples as
`../UC/A/...`, relative to Programs/, and the manual says the folder structure must stay as it is. GUI/ and
`Osiris Piano.bank.xml` are for Plogue's sforzando (a bank file to register; not needed by sfizz), kept so the
directory is upstream's. The manual (PDF) and upstream's change notes go to /usr/share/doc/sfz-osiris-piano. The
install moves the samples rather than copying them, to keep the build's disk use down.

## Version

GitHub release v0.925 (2026-07-04), not marked as a pre-release; asset Osiris_Piano_0925.zip. Upstream's
beta_notes.txt calls every version so far "Beta" (0.900 to 0.925); there is no version without that word, and
the GitHub release is the project's release, so it is packaged as one (cf. docs/audio-plugins.md's row).

## Source

github.com/sfzinstruments/Osiris_Piano, release v0.925, Osiris_Piano_0925.zip (pinned sha256, hashed while
streaming; 459 MB). One top directory, `Osiris Piano`, where the build starts.

## Licence

CC0-1.0: the zip's `license` file is the CC0 1.0 Universal legal code (the repository's licence is CC0-1.0 too;
beta_notes.txt: "Beta 0.923: CC0 license added."). The recipe checks the file's title line.

## AppStream

files/org.fenriros.sfz.OsirisPiano.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor, lmms and
element (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, piano, grand piano.

## History (newest first)

- 0.925 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
