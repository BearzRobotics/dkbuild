# vitalium-presets-nahush

Vitalium presets, wavetables and LFO shapes by nahush (github.com/nahush2321/Vitalium-presets): 229 presets,
89 .vitaltable wavetables, 55 .vitallfo LFO shapes. The README: "some presets that i have made with vitalium along
with wavetables and lfo shapes. These all wavetables are made by me."

## Source

Git snapshot, **opted in by the maintainer** (2027-01-01: "opt in all four"; the repository has no releases or tags):
the main branch's head, commit 025728f9a630d921050cf7eac0d514baee6b6994 (2022-04-13), as GitHub's archive.

## Licence

GPL-3.0 (LICENSE is the GPL 3 text; GitHub shows GPL-3.0; no "or later" statement, hence GPL-3.0-only). All
presets name "nahush" as author and were saved by Vital/Vitalium 1.0.6; none is Vital factory content.

## Left out

Nine presets embed a sample other than the built-in White Noise: CHIRPING ("cooker shitty3 close"), awesome sound
("kadhai"), base sound ("DarkSynth1-2"), chords3 ("DarkSynth1-0"), crashing Lighting ("DarkSynth2"), delay sounds
("scratching sling"), frequency changes and frequency changes1 ("atmosphere"), some soujnd 3 ("pipe rill"). The README
claims the wavetables as the author's own but says nothing of samples; some may be the author's recordings, the
"DarkSynth" ones look like a sample pack. Left out as of unclear origin (220 presets shipped). Maintainer's call.

## Install

Installed in /usr/share/vitalium/Nahush/ (Presets/*.vital, Wavetables/, LFOs/; the repository's "Presets (1)" folder becomes Presets), the system preset directory vitalium scans after the user's own
(vitalium's patches/system-presets.patch): the pack appears as a folder in Vitalium's preset browser. No AppStream add-on:
Vitalium is plugins only and has no desktop entry (catalog id) for an add-on to extend. Presets saved by Vital 1.0.x
load in Vitalium 1.0.6 (it refuses only a newer feature version, 1.1 and later).

## History (newest first)

- 0_git20220413 r1 (2027-01-01, the maintainer: Vitalium preset packs, snapshots opted in): written. Not built.
