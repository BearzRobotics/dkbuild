# freepats-gm-percussion

The FreePats General MIDI percussion set, version 2020-08-22: the standalone version of the drum kit in the FreePats
General MIDI bank (soundfont-freepats-gm) with more layers per sound (randomised), 43 of the 47 GM level 1 drum
sounds (the cuicas and timbales are still missing upstream). In the three formats upstream publishes:

- Hydrogen drumkit "FreePats GM set 20200822" in /usr/share/hydrogen/data/drumkits (as hydrogen-drumkits-avl),
- SFZ instrument (WAV samples) in /usr/share/sfz/freepats-gm-percussion (as sfz-cowsynth),
- SF2 soundfont in /usr/share/soundfonts/FreePatsGM-Percussion-20200822.sf2 (one preset, bank 0 program 0).

About 50 MiB downloaded (three .tar.xz of 15, 20 and 15 MiB), about 75 MiB installed. No dependency on Hydrogen:
each format is for different programs, and the package is useful without any one of them.

## Source

freepats.zenvoid.org/SoundSets/GM-PercussionSet/, FreePatsGM-Percussion-{H2,SFZ,SF2}-20200822.tar.xz (pinned
sha256), `unpack = false` so install unpacks each into its own directory; the H2 archive holds the .h2drumkit
(itself a gzipped tar) beside the licence texts.

## Licence

GPL-3.0-or-later with FreePats' exception for compositions, stated in readme.txt (the same file in all three
archives; the recipe checks that) and in the kit's drumkit.xml ("GNU GPL v3 + special exception"). SPDX has no
identifier for the exception. readme.txt gives each sound's author, origin and licence: CC0-1.0 and
GPL-2.0-or-later + exception sounds, all compatible with the set's GPL 3. Installed: gpl.txt, cc0.txt, readme.txt.

## AppStream

files/org.fenriros.FreePatsGMPercussion.metainfo.xml, an add-on extending org.hydrogenmusic.Hydrogen, ardour9,
carla, org.rncbc.qtractor, lmms, org.musescore.MuseScore and org.rncbc.qsynth.

## History (newest first)

- 20200822 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
