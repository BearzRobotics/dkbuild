# sfz-ganjo

Ganjo: a sampled SX 6-string banjo (guitar banjo, "guitjo"), recorded, edited and mapped by itsclipping, as one SFZ
instrument (ganjo.sfz) over 61 WAV samples with round robins, and a picture (ganjo.png). 24 MB. Played by the sfizz
plugin (sfizz-ui) in Ardour, Carla or LMMS, by `sfizz_jack` (sfizz), or by Carla's own SFZ player.

Installed in /usr/share/sfz/ganjo/ (one directory per instrument under /usr/share/sfz, as sfz-cowsynth). The zip's
Common/placeholder.txt ("a temp file to make a folder") is left out.

## Source

GitHub sfzinstruments/ganjo, release v1.000 (2023-02-08), asset ganjo-v1.000.zip (one top directory, ganjo/). The SFZ
file names samples with backslashes (`Common\Banjo_Common - E3.wav`); sfizz's parser turns them into slashes.

## Licence

CC0-1.0 (LICENSE.md in the zip; the repository's licence is CC0-1.0 too).

## AppStream

files/org.fenriros.sfz.Ganjo.metainfo.xml, an add-on extending `ardour9`, `carla` and `lmms`; keywords sfz, sampler,
instruments, samples, banjo, guitar.

## History (newest first)

- 1.000 r1 (2027-01-01, the user: Ardour plugins like Sfizz and Geonkick; free SFZ instruments for sfizz): written.
  Not built.
