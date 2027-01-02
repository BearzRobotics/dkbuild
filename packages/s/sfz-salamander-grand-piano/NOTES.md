# sfz-salamander-grand-piano

Salamander Grand Piano by Alexander Holm (a Yamaha C5: 16 velocity layers sampled in minor thirds, hammer noise
and string resonance releases, pedal noises), as the SFZ instrument with FLAC samples that Roberto Gordo Saez
assembled for the FreePats project (V3+20200602). Two mappings: `SalamanderGrandPiano-V3+20200602.sfz` and
`SalamanderGrandPianoRetuned-V3+20200602.sfz` (Markus Fiedler's retuning), over 641 FLAC samples. 742 MB
downloaded, about as much installed (FLAC does not compress further). The same recording as
soundfont-salamander-grand-piano (the SF2, for MuseScore and FluidSynth); this one is for SFZ players: the sfizz
plugin (sfizz-ui) in Ardour, Carla, Qtractor, LMMS or Element, `sfizz_jack` (sfizz), liquidsfz and Carla's own SFZ
player.

FreePats also publishes the original WAV sets (44.1 kHz/16 bit and 48 kHz/24 bit); the FLAC set is packaged (the
same audio, less space; sfizz and liquidsfz read FLAC through libsndfile/dr_flac).

Installed in /usr/share/sfz/salamander-grand-piano/ (one directory per instrument under /usr/share/sfz, as
sfz-cowsynth). The install moves the samples rather than copying them, to keep the build's disk use down.

The version is FreePats' `V3+20200602`, written `3_p20200602` for apk, as soundfont-salamander-grand-piano.

## Source

freepats.zenvoid.org, SalamanderGrandPiano-SFZ+FLAC-V3+20200602.tar.gz (pinned sha256, hashed while streaming;
742 MB). One top directory, unpacked by dkbuild.

## Licence

CC-BY-3.0: readme.txt ("Published under the terms of the Creative Commons Attribution 3.0 license", with the link,
and the original README's "Licence: CC-by"). The archive has no separate licence file; the readme, which carries the
attribution, is installed as the licence. The recipe checks both lines.

## AppStream

files/org.fenriros.sfz.SalamanderGrandPiano.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor,
lmms and element (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, piano, grand piano.

## History (newest first)

- 3_p20200602 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
