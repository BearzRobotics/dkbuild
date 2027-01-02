# hydrogen

Hydrogen (GPL-2.0-or-later): a pattern-based drum machine and sampler. 1.2.x builds with Qt 5 or Qt 6
(`WANT_QT6`); Qt 6 here, as Arch.

## Sources

- The GitHub tag archive (the SourceForge "1.2.7 Sources" tarball is the same file, same sha256).
- The `data/doc` git submodule (hydrogen-music/documentation) at the commit the 1.2.7 tag pins, 56db040: the manual
  and tutorial as ready HTML, which Hydrogen's Help menu opens. Its `res/` (docbook.css/js) is MIT, hence the
  `AND MIT`.

The program's core library (`libhydrogen-core-1.2.7.so`) is shared only (`WANT_SHARED`, one or the other): it is named
by release and used only by hydrogen, h2cli and h2player, so there is no static copy for other programs.

## Default audio

Upstream's default driver is "Auto", which tries JACK, PulseAudio, ALSA, OSS, PortAudio in that order. Under
PipeWire, libjack always connects, and Hydrogen then wires its outputs to `alsa_pcm:playback_1/2` (a jackd name that
does not exist in PipeWire) or, failing that, to the first two JACK input ports the server lists, which are not
necessarily the default output. The recipe sets `<audio_driver>PulseAudio</audio_driver>` in
`/usr/share/hydrogen/data/hydrogen.default.conf` (the system file a new user's `~/.hydrogen/hydrogen.conf` starts
from): PipeWire's pulse server plays it on the default output and follows a change of it. The ALSA device in that
file is already `default` (PipeWire, through /etc/alsa/conf.d). Hydrogen has no audio input (MIDI input only: ALSA
sequencer by default, which PipeWire bridges).

## Software centre

Desktop entry `org.hydrogenmusic.Hydrogen.desktop` (catalog id org.hydrogenmusic.Hydrogen): Name=Hydrogen,
GenericName=Drum Machine, Comment=Create drum sequences, Keywords=audio;sound;jackd;sampler;drum; (upstream). The
install appends drums;drum machine;beat;rhythm;music;sequencer;.

## Drumkits

The release ships two: GMRockKit and TR808EmulationKit (GPL, in data/drumkits). More kits are packaged as add-ons
(hydrogen-drumkits-avl, hydrogen-drumkit-forzee-stereo, hydrogen-drumkit-circafrique) that install into
`/usr/share/hydrogen/data/drumkits` and extend org.hydrogenmusic.Hydrogen in the catalog. The demo songs in
data/demo_songs say `<license>Unknown license</license>` in their files; they are part of upstream's GPL release tree.

## Options

Built: JACK, PulseAudio, ALSA, PortAudio, PortMidi, OSC (liblo), LADSPA, LRDF, libarchive, CppUnit tests. Off, with
the reason in the recipe: the rubberband library (upstream marks it experimental with wrong timing; the rubberband
program is used instead, a rundep), LASH (dead project), OSS (not Linux).

## History (newest first)

- 1.2.7 r1 (2027-01-01, the user: music apps): written. Not built.
