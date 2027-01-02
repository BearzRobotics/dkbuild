# drumlabooh-kits

Drum kits for Drumlabooh (packages/d/drumlabooh) from its author's drum_sklad repository, installed in
/usr/share/drumlabooh-kits, one of the directories Drumlabooh scans (kits.cpp; also ~/drum_sklad,
~/drumlabooh-kits, /usr/share/drumrox-kits and Hydrogen's drumkit directories).

## Source and size

drum_sklad release 8.0.0 (2026-12-31, the one drumlabooh 15.0.0's CMakeLists.txt names), the GitHub tag archive:
227 MB download, 38 kits, about 300 MB unpacked. Installed: 8 kits, about 45 MB. A large download, opted in by the
maintainer (2027-01-01).

## Which kits, and why (the user: check each kit's licence)

The repository's LICENSE says the samples are released into the public domain, but many kits are samples of other
people's recordings or of commercial instruments' sample ROMs, which the repository's author cannot put in the public
domain. Installed only the kits whose info.txt shows a clear source:

- Jazzkit: two freesound.org packs, both CC0 (bigjoedrummer "Gretsch drums", shpira "Jazz Gretsch Big Cymbals"; the
  packs' freesound_readme.txt are installed with the licence).
- Tabla: freesound.org pack by mmiron, CC0.
- Tamil, TamilMultiLayered: freesound.org samples by mathan24, public domain (CC0).
- Wooden: made by the author from public-domain freesound samples.
- Avangard: the author's, synthesized with Uhhyou Web Synthesizers (the synthesizer's output, not samples).
- OM Kit, RITM: the author's, synthesized by Drumlabooh's own engine.

Left out, for the maintainer to decide:

- Sample-ROM and recorded drum machines and synths with no stated recordist or licence: ARP Axxe, Drumulator (E-mu's
  8-bit ROM samples), ELI CompuRhythm CR 7030, Elgam Carousel, Fricke MFB512, GEM Drum15, Klone Dual Percussion
  Synthesiser, MTI AO-1, SoundMaster SR-88, Technics PCM DP50 (a PCM machine's samples), Watford Rhythm Generator,
  Golden Farthing (no source given).
- Taken from archive.org's "drum-machines-collection" (no licence there): ASR-X Pro, Formanta Polivoks.
- Cheetah SpecDrum Standard/Afro/Electro/Latin: the samples of a commercial ZX Spectrum product (sold kits).
- Lel-DR8, Lel-PSR: dumps of the Soviet machines' WaveROMs by a third party (edward_dtech.txt), no licence.
- Rokton UDS: "sampled by Antalio", linked from a torrent tracker, no licence.
- Sixties Rock, Sixties Basic: Scott McLean's and M-Rose Productions' free kits: royalty-free *use*, redistribution
  not granted in the quoted terms.
- Choosy House Kit: SampleSwap's notice (redistribution with the notice, "please do not sell", no guarantee the
  sounds are free of copyright).
- Diskach, Sopromat: generated with dopeloop.ai's beat maker; the site's page states no terms for its output.

## Decisions

Data package: `!check` (nothing to run) and `!strip` (no ELF files), as ultrastar-songs-libre. The docs/ directory
(descriptions of the synthesis presets, by the author) goes to /usr/share/doc/drumlabooh-kits. Drumlabooh does not
depend on this package (it also plays Hydrogen and SFZ kits).

## History (newest first)

- 8.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
