# foo-yc20

Sampo Savolainen's emulation of the Yamaha YC-20 combo organ (1969), written in Faust (the generated C++ is in the
tarball, gen/; no Faust needed): two manual sections with drawbars, a bass manual, percussion, vibrato and a
"realism" switch (oscillator detune, percussion and drawbar bleed). Three forms:

- `foo-yc20`: JACK program with a GTK 2 window of the organ's panel (desktop entry upstream; search words added);
- `foo-yc20-cli`: the same without a window, controlled over MIDI CCs (README lists them);
- `foo-yc20.lv2`: LV2 instrument with the same panel as a GTK 2 UI (Ardour shows it in-process; Carla through its
  GTK 2 bridge).

## Source and licence

1.3.0 (2015-05-20) is the last release; upstream's master has later work (2018-2022: LV2 atom port, oscillator
precalculation, a console) but no release since, so the recipe takes 1.3.0 (rule 6) and patches the one thing that
stops its LV2 plugin loading today (below). The release asset, not the tag archive: it has `VERSION=1.3.0` in the
Makefile, the archive an empty version.

Licence: GPL-3.0-or-later: every source and Faust file says "version 3 ... or (at your option) any later version";
LICENSE is the GPL-3 text. The inventory's "BSD-3-Clause/GPL mix" is not borne out: the only other code is the old
LV2 extension headers under include/lv2 (LGPL-2.0-or-later, headers only), which the patched plugin no longer uses.

## Decisions

- patches/lv2-atom.patch: 1.3.0's LV2 plugin requires the `event` and `uri-map` extensions, deprecated since LV2 1.0
  (2012). Ardour 9 no longer offers them (its lv2_plugin.cc gives urid map/unmap and rejects a plugin with an
  unsupported required feature), so without the patch the organ would not load in Ardour at all. The patch moves
  the MIDI input to an atom sequence with `urid:map` (same port index 2 and symbol `midi`, so sessions keep their
  connections) and takes the run loop as upstream master has it (commit c8ab9d3, after 1.3.0): that loop also moves
  the output pointers forward after each segment, where 1.3.0 wrote every segment before a MIDI event to the start
  of the buffer. setup checks that the patch is in and no event/uri-map is left.
- CFLAGS given to make: replaces the Makefile's default `-O3 -mtune=native -march=native -mfpmath=sse -ffast-math
  -ftree-vectorize` (used only when CFLAGS is empty); ours plus upstream's `-ffast-math`.
- The GTK 2 LV2 UI and the GTK 2 program stay GTK 2 (gtk+2 is in the tree); no port.
- Not built; `clang++ -fsyntax-only -march=x86-64` passes on every source file (patched), against the repository's
  GTK 2, cairo, LV2 and JACK (pipewire) headers.

## Default audio

The JACK program opens its client with `JackNullOption` (jackd would be started if one is installed and none runs;
under PipeWire, pipewire-libs' libjack.so.0 serves it). Upstream connects nothing; since 2015 upstream's master only
picks a MIDI input. patches/default-ports.patch connects the mixed mono output `output`, after activation, to the
first two physical playback ports found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)` (both sides;
the first twice on a mono device), not jackd's `system:playback_*` names, as geonkick and zita-at1 do here. PipeWire's
libjack lists the default sink's ports first, so the organ plays on the desktop's default output. The separate
`treble` and `bass` outputs and the `midi in` port are left for the user. No audio input. Not tested on a running
system.

## Add-on

files/org.fenriros.lv2.FooYC20.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms and org.zrythm.Zrythm
(an instrument: not Audacity).

## History (newest first)

- 1.3.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, with lv2-atom.patch and
  default-ports.patch. Not built.
