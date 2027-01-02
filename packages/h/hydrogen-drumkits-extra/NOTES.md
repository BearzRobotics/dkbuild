# hydrogen-drumkits-extra

Twelve more free drumkits for Hydrogen, from Hydrogen's sound library on SourceForge and from Hydrogen's online kit
list (the "Import/online" dialog; http://hydrogen-music.org/feeds/drumkit_list.php points at hydro.smoors.de for
the last two), each with a licence its own files state:

| kit | what | licence |
|-----|------|---------|
| Gimme A Hand 1.0 | hand percussion: cajon, bongos, maracas, claps (Glen MacArthur) | "GPL", no version: GPL-1.0-or-later |
| ElectricEmpireKit, HardElectro1, VariBreaks | synthesised electro, techno and breakbeat kits (Artemiy Pavlov) | GPL-2.0-or-later |
| Millo-Drums_v.1, Millo_MultiLayered2, Millo_MultiLayered3 | a Ludwig kit, three versions (Emiliano Grilli) | GPL-2.0-only |
| ColomboAcousticDrumkit | wooden acoustic kit (Marcos Guglielmetti, 2006) | GPL-2.0-or-later with an exception for compositions |
| BJA_Pacific | a Pacific acoustic kit, many layers (Bransin James Anderson, kit by Luc Tanguay) | CC BY-SA 3.0 United States |
| SF3007-2011-Set-03 | a Sonor Force 3007 acoustic kit (Rainer Steffen Hain) | WTFPL |
| rumpf_kit_z01_h2 | percussion and beats, 24-bit FLAC (Emanuel Rumpf, 2012) | CC-BY-3.0 |
| belofilms_GuitarStrums | acoustic guitar strums and slides, 4 layers, 96 kHz FLAC (Gabriel Verdugo Soto) | CC-BY-3.0 |

About 173 MiB downloaded, 194 MiB installed; belofilms' guitar strums are 137 MiB of that. Installed in
/usr/share/hydrogen/data/drumkits beside the kits Hydrogen ships (GMRockKit, TR808EmulationKit) and the other
hydrogen-drumkit* packages. An AppStream add-on (org.fenriros.drumkits.Extra) offers it on Hydrogen's page.

Version: the kits have none; 2018.08.18 is the newest upload date among them (Gimme A Hand 1.0 on SourceForge).

## Licences, and how each was settled

The install script greps each statement below, so a changed archive stops the build. files/README, installed in
/usr/share/licenses/hydrogen-drumkits-extra, lists them for users.

- Gimme A Hand 1.0: drumkit.xml says `GPL` with no version; GPL section 9 then lets the recipient choose any
  version, hence GPL-1.0-or-later (Debian's hydrogen-drumkits, which ships it, records GPL-2).
- ElectricEmpireKit, HardElectro1, VariBreaks: drumkit.xml `GPL`, the GPL 2 text (LICENCE) beside the first two;
  Debian's copyright file quotes the author (2017-09-18) confirming they are his own work under the GPL and
  leaving the version to the distributor: GPL-2.0-or-later, as Debian.
- Millo kits: drumkit.xml `<licence>GPL</licence>` and the GPL 2 text beside each: GPL-2.0-only, as Debian.
- ColomboAcousticDrumkit: README in the kit (GPL 2 or later plus a composition exception), COPYING beside it.
- BJA_Pacific: drumkit.xml "Attribution-Share Alike 3.0 United States". SPDX has no id for the US port of
  BY-SA 3.0, hence LicenseRef-CC-BY-SA-3.0-US. The archive, made on a Mac, carries AppleDouble `._*` files, which
  install deletes (metadata, not samples).
- SF3007-2011-Set-03: drumkit.xml and LICENSE, WTFPL 2; recorded by the author ("Recorded with the Phonic Helix
  Board MKII and Audacity in 2011").
- rumpf_kit_z01_h2: README.txt "License is CC-BY", linking CC BY 3.0 (drumkit.xml the same).
- belofilms_GuitarStrums: drumkit.xml "CC-BY 3.0 Unported", "Made with my own samples".

Millo_MultiLayered2 names two samples its archive lacks (misc_Cowbell.flac and a placeholder emptySample.flac):
upstream's kit as published, the test expects it; Hydrogen plays the kit without them.

## Kits not packaged, and why

From the same two lists, besides the kits already packaged (hydrogen-drumkits-avl, hydrogen-drumkit-circafrique,
hydrogen-drumkit-forzee-stereo, and GMRockKit/TR808EmulationKit in hydrogen):

- The Black Pearl 1.0 (GPL): the older release of AVL's Black Pearl, which hydrogen-drumkits-avl ships in its
  2023 repack (AVLDrumkits-BlackPearl-2023).
- BeatBuddy Kit (GPL): its info says it includes ErnysPercussion's cabasa, and ErnysPercussion states no licence.
- Dave Grohl, Ian Paice, John Bonham, Travis Barker, Tre Cool (Guilherme Passos, 2023): "CC BY" with no version
  and no source for the samples; DeathMetal: "CC-Attribution", no version; Denon CRB-90: "CC-BY-SA", no version.
  A maintainer decision (a versionless CC licence has no SPDX id).
- Audiophob ("CC0"): its info says "Cheap sounds from freesound.org with no copyright", and its file names are
  2007-era freesound ids, when freesound used CC Sampling Plus 1.0 (the same question as Sonatina: undecided).
- K-27_Trash_Kit: "Green Open Music License", a non-standard licence; Lightning1024: "Free!!!".
- No licence at all: 3355606kit, Boss_DR-110, EasternHop-1, ErnysPercussion, HipHop-1, HipHop-2 (chopped from a
  Roland expansion board), Synthie-1, TD-7kit, Techno-1, TR808909, YamahaVintageKit (Hollow Sun's samples).
  Classic-626 and Classic-808 carry a GPL 2 text but are recordings of Roland machines' sounds by third parties
  (Classic-808's drumkit.xml says "Public Domain"); Debian leaves them out too, and so does this package.
- JazzFunkKit ("All Rights Reserved"), GSCW Kit 1 and 2 and the Roland_MC-307 kits ("Do not redistribute"),
  "Drumkit excepcional" ("creative commons", no licence named).

## Sources

SourceForge (downloads.sourceforge.net, as the other hydrogen-drumkit* recipes) for ten kits; hydro.smoors.de for
rumpf_kit_z01_h2 and belofilms_GuitarStrums, over http: its https certificate is for another host name. Every file
is pinned by sha256. `unpack = false` and `name` (no spaces) on each; install untars them into Hydrogen's
directory.

## History (newest first)

- 2018.08.18 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02, the maintainer: the kits with versionless CC terms or samples of unclear origin (the five drummer-name kits, DeathMetal, Denon CRB-90, Audiophob) stay out.
