# sfz-upright-piano-kw

Upright Piano KW: a Kawai upright piano recorded in a living room by Gonzalo and Roberto for the FreePats project
(version 2022-02-21), as an SFZ instrument over 66 FLAC samples (with a photo of the piano). 32 MiB downloaded and
installed. The same recording as soundfont-upright-piano-kw (the SF2, for MuseScore and FluidSynth); this one is
for SFZ players: the sfizz plugin (sfizz-ui) in Ardour, Carla, Qtractor or LMMS, `sfizz_jack` (sfizz), liquidsfz
and Carla's own SFZ player.

Upstream publishes the SFZ with WAV or FLAC samples; FLAC is packaged (half the size, the same audio; sfizz and
liquidsfz read FLAC through libsndfile/dr_flac). FreePats' 2019 "small" and "small bright" variants are not
packaged.

Installed in /usr/share/sfz/upright-piano-kw/ (one directory per instrument under /usr/share/sfz, as sfz-cowsynth).

## Source

freepats.zenvoid.org, UprightPianoKW-SFZ+FLAC-20220221.7z (pinned sha256). dkbuild does not unpack .7z: install
unpacks it from /build/sources with 7zip's `7zz` (a host dependency), as soundfont-upright-piano-kw does.

## Licence

CC0-1.0 (readme.txt: "Creative Commons CC0 public domain dedication"; cc0.txt installed as the licence). The
recipe checks the readme.

## AppStream

files/org.fenriros.sfz.UprightPianoKW.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor and
lmms (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, piano.

## History (newest first)

- 20220221 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
