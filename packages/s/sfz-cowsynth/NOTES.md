# sfz-cowsynth

Karoryfer Cowsynth (Karoryfer Lecolds, 2014): samples of a replica of medieval bagpipes used as the oscillators of a
synthesizer, as SFZ instruments: 17 .sfz mappings (Wheezy, Lonely, Asthmatic, Shifty, Fancy in organ, pad and pluck
variants; Baggy and Doc, bagpipe emulations with drones and key switches) over 40 WAV samples. 14 MB. Played by the
sfizz plugin (sfizz-ui) in Ardour, Carla or LMMS, by `sfizz_jack` (sfizz), or by Carla's own SFZ player.

Installed in /usr/share/sfz/cowsynth/ (one directory per instrument under /usr/share/sfz; this and sfz-ganjo are the
first, no earlier convention in the tree). The readme (what each mapping does) in /usr/share/doc/sfz-cowsynth. The
readme's note: the parameter controls use CC 100 and above, laid out for Plogue Sforzando; sfizz reads the same
opcodes, but its editor shows them by number.

## Source

GitHub sfzinstruments/karoryfer.cowsynth, release v1.001 (2022-11-04), asset Karoryfer.Cowsynth.v1.001.zip (its
entries have one top directory, Cowsynth/). The SFZ files name samples with backslashes (`natural\f3.wav`); sfizz's
parser turns them into slashes.

## Licence

CC0-1.0 (LICENSE in the zip; the repository's licence is CC0-1.0 too). The readme also says "Royalty-free for all
commercial and non-commercial use. Copyright 2014 Karoryfer Lecolds."

## AppStream

files/org.fenriros.sfz.Cowsynth.metainfo.xml, an add-on extending `ardour9`, `carla` and `lmms` (the hosts that play
it, through sfizz or, in Carla, directly); keywords sfz, sampler, instruments, samples, synthesizer, bagpipes.

## History (newest first)

- 1.001 r1 (2027-01-01, the user: Ardour plugins like Sfizz and Geonkick; free SFZ instruments for sfizz): written.
  Not built.
