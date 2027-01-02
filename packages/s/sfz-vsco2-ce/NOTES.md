# sfz-vsco2-ce

VS Chamber Orchestra 2: Community Edition (Versilian Studios, Sam Gossner and Simon Dalzell; sample cutting by Elan
Hickler), version 1.1.0 (2019-01-17): a free orchestral library as 75 SFZ instruments over 3168 WAV samples.
Strings (solo violin, violin, viola, cello and double bass ensembles: sustain, vibrato, pizzicato, spiccato,
tremolo, key-switched "-KS" patches), woodwinds (flute, piccolo, oboe, clarinet, bassoon), brass (horn, trumpet
with mutes, trombone, tuba), percussion (timpani, glockenspiel, xylophone, marimba, tubular bells, a GM-style kit),
harp, organ and two upright pianos. It also carries the raw, unmapped folders "Miscellania Raw" and
"VSCO 1 Percussion" (legacy VSCO 1 samples; a few are in .rar/.zip/.mp3 as upstream left them), kept as part of
the library. 2.3 GB downloaded (the WAVs compress in the tar.gz), 3.2 GB installed: the largest sfz-* package. Played by the sfizz plugin
(sfizz-ui) in Ardour, Carla, Qtractor, LMMS or Element, by `sfizz_jack` (sfizz) and liquidsfz.

docs/audio-plugins.md's row says "SFZ + SF2": the 1.1.0 tag has no SF2, only SFZ.

Installed in /usr/share/sfz/vsco2-ce/ (one directory under /usr/share/sfz, as sfz-cowsynth; the whole library in
one, as upstream lays it out). Each .sfz at the top sets `default_path` to its sample folder with backslashes
(`Strings\Harp\`), which sfizz turns into slashes; every sample the 75 instruments name (2034) was checked against
the tag's file list, case and all, and all are there. README.md, Readme.txt and "How To Install.txt" go to
/usr/share/doc/sfz-vsco2-ce. The install moves the samples rather than copying them, to keep the build's disk use
down.

Left out: the nine .ariax files, Plogue ARIA ensemble presets; "How To Install.txt" says they name the author's
Windows paths (C:/Users/...) and must be edited by hand before ARIA can load them, and no player in the tree reads
them.

## Source

GitHub sgossner/VSCO-2-CE, tag 1.1.0. The 1.1.0 release has no assets (its README's "Quick Download of SFZ version
1.1.0" points at the release page, whose download is the tag's source archive), so the source is the tag archive,
archive/refs/tags/1.1.0.tar.gz (pinned sha256, hashed while streaming). One top directory, VSCO-2-CE-1.1.0, where
the build starts. The repository is archived upstream ("completed active development in 2019 with version 1.1.0").

## Licence

CC0-1.0: the tag's LICENSE is the CC0 1.0 Universal legal code (the repository's licence is CC0-1.0 too). The
recipe checks its title line. Readme.txt adds requests, not conditions: "We ask that you do not sell the samples
directly", credit to Versilian Studios/Sam Gossner and Ivy Audio/Simon Dalzell where applicable.

## AppStream

files/org.fenriros.sfz.VSCO2CE.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor, lmms and
element (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, orchestra, strings, violin,
cello, woodwinds, flute, brass, trumpet, percussion, timpani, harp, organ, piano.

## History (newest first)

- 1.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
