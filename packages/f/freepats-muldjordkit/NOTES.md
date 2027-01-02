# freepats-muldjordkit

MuldjordKit, FreePats version 2020-10-18: Lars Muldjord's MuldjordKit 3 for DrumGizmo (a metal/rock kit recorded
in 2009: two kicks, three rack toms, a floor tom, snare, hi-hat, two crashes, two rides, a china), mixed down to
stereo by Roberto for the FreePats project, with velocity layers and round robins. The kit's drums are on notes
48-66, not General MIDI. In the three formats upstream publishes:

- Hydrogen drumkit "MuldjordKit 20201018" in /usr/share/hydrogen/data/drumkits (133 MiB of FLAC),
- SFZ instrument with FLAC samples in /usr/share/sfz/muldjordkit (160 MiB),
- SF2 soundfont in /usr/share/soundfonts/MuldjordKit-20201018.sf2 (209 MiB; upstream's name has a space, the
  installed file has a hyphen instead).

About 340 MiB downloaded and 500 MiB installed: the largest recipe of this batch. Upstream's SFZ with WAV samples
(223 MiB) is not packaged: the FLAC one is the same audio. The original 16-channel DrumGizmo kit (2.5 GB) is
drumgizmo-kit-muldjordkit in docs/audio-plugins.md, not this package. No dependency on Hydrogen: each format is
for different programs. If the maintainer prefers smaller packages, the three formats split cleanly by path
(a decision, not done).

## Source

GitHub freepats/muldjordkit, release 2020-10-18 (published 2024-10-19), assets MuldjordKit-20201018.h2drumkit,
MuldjordKit-SFZ+FLAC-20201018.7z (saved as MuldjordKit-SFZ-FLAC-20201018.7z) and MuldjordKit-SF2-20201018.7z,
pinned by sha256. dkbuild does not unpack .7z: install unpacks them with 7zip's `7zz` (a host dependency), as
soundfont-upright-piano-kw does; the .h2drumkit (a gzipped tar) is fetched with `unpack = false` and untarred into
Hydrogen's directory, as hydrogen-drumkits-avl does.

## Licence

CC-BY-4.0: README.txt (the original kit by Lars Muldjord, "released under the Creative Commons Attribution 4.0
International License"), LICENSE.txt (the CC BY 4.0 text; the same in the SF2 archive), the kit's drumkit.xml
("Creative Commons Attribution 4.0") and the GitHub repository's licence. The recipe checks README, LICENSE and
drumkit.xml. Attribution: Lars Muldjord; FreePats version by Roberto (README.txt installed in /usr/share/doc).

## AppStream

files/org.fenriros.FreePatsMuldjordKit.metainfo.xml, an add-on extending org.hydrogenmusic.Hydrogen, ardour9,
carla, org.rncbc.qtractor, lmms, org.musescore.MuseScore and org.rncbc.qsynth.

## History (newest first)

- 20201018 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
