# sfz-salamander-drumkit

The Salamander Drumkit by Alexander Holm (2012; the author of the Salamander Grand Piano): a home-built birch kit
(kick, two snares, two toms) with Paiste, Stagg and Masterworks cymbals, recorded with overhead microphones, few
velocity layers but many round-robin samples per layer. Eight SFZ mappings: ALL.sfz (the whole kit, General MIDI
drum notes 35-64) and one per instrument (kick, snare, hihat, hitom, lotom, ride, crashesFX), over 536 WAV samples
in OH/ (4 of them named by no mapping; kept, as upstream ships them). 343 MiB downloaded, 480 MiB installed.
Played by the sfizz plugin (sfizz-ui) in Ardour, Carla, Qtractor, LMMS or Element, by `sfizz_jack` (sfizz),
liquidsfz and Carla's own SFZ player.

The mappings name samples with backslashes (`OH\kick_OH_FF_1.wav`); sfizz turns them into slashes (the test plays
the snare through ALL.sfz). That liquidsfz does the same has not been checked.

Installed in /usr/share/sfz/salamander-drumkit/ (one directory per instrument under /usr/share/sfz, as
sfz-cowsynth). The install moves the samples rather than copying them, to keep the build's disk use down.

Upstream calls it v1 (the archive's name, salamander_drumkit_v1; files dated 2012-09-21); the version is `1`.

## Source

download.linuxaudio.org/musical-instrument-libraries/sfz/salamander_drumkit_v1.tar.7z (pinned sha256, hashed while
streaming; 343 MiB), the linuxaudio.org mirror the author's own page points to. A 7z holding one tar: dkbuild
does not unpack .7z, so the install pipes `7zz x -so` (7zip, a host dependency) into tar, as the 7z recipes
sfz-upright-piano-kw and freepats-muldjordkit use 7zz.

## Licence

CC-BY-SA-3.0: the readme (upstream's file is named REAMDE) says "Licence: CC-by-sa" with the
creativecommons.org/licenses/by-sa/3.0/ link, and adds that the share-alike condition applies only to modified
samples or new sample libraries made from them, not to music produced with them. The archive has no separate
licence file; the readme, which carries the attribution, is installed as the licence (as README). The recipe
checks both lines.

## AppStream

files/org.fenriros.sfz.SalamanderDrumkit.metainfo.xml, an add-on extending ardour9, carla, org.rncbc.qtractor,
lmms and element (as the other sfz-* recipes); keywords sfz, sampler, instruments, samples, drums, drum kit,
percussion.

## History (newest first)

- 1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
