# soundfont-freepats-gm

The FreePats General MIDI sound set, version 2022-10-26, put together by Roberto (zenvoid.org) for the FreePats
project: an incomplete but entirely free GM bank, 45 melodic instruments (pianos, electric pianos, organs, guitars,
basses, strings, brass, reeds and more) and a 43-sound percussion kit (bank 128). The SF2 file, 227 MiB downloaded
(.7z), 307 MiB installed, in /usr/share/soundfonts beside the other soundfonts (soundfont-fluid keeps the
`default.sf2` link; this one does not take it over).

Upstream also publishes the same set as SFZ (WAV or FLAC); only the SF2 is packaged: every SoundFont player in the
tree (FluidSynth, Qsynth, MuseScore, LMMS, Carla, Ardour's ACE Fluid Synth, fluida-lv2) reads it, and an SFZ copy
of the same samples would double the size. The standalone percussion set with more layers is
freepats-gm-percussion.

## Source

freepats.zenvoid.org, FreePatsGM-SF2-20221026.7z (pinned sha256). dkbuild does not unpack .7z: the archive is
copied to /build/sources and install unpacks it with 7zip's `7zz` (a host dependency), as
soundfont-upright-piano-kw does.

## Licence

GPL-3.0-or-later with FreePats' exception for compositions ("if you create a composition which uses these sounds
... these sounds do not by themselves cause the entire composition as a whole to be covered by the GNU General
Public License"), stated in readme.txt and on the download page; SPDX has no identifier for the exception, so it
is written here and the recipe checks that readme.txt carries it. readme.txt lists each instrument's author,
origin and licence: 91 CC0-1.0, 28 GPL-2.0-or-later + exception, 4 GPL-3.0-or-later + exception (all compatible
with the set's GPL 3). Installed in /usr/share/licenses/soundfont-freepats-gm: gpl.txt, cc0.txt, readme.txt.

## AppStream

files/org.fenriros.soundfont.FreePatsGM.metainfo.xml, an add-on extending org.musescore.MuseScore,
org.rncbc.qsynth, lmms, carla and ardour9.

## History (newest first)

- 20221026 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
