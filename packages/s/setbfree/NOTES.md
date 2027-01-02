# setbfree

setBfree (Fredrik Kilander, Will Panther, Robin Gareus, Ken Restivo): a DSP tonewheel organ modelled on the Hammond
B3 and the Leslie rotary speaker: drawbars for three manuals, percussion, vibrato/chorus scanner, key click,
overdrive, reverb and the rotary speaker, MIDI-controlled, with programs and configurations. Built here:

- `setBfreeUI`: the organ with its OpenGL GUI as a JACK program (robtk's jackwrap around the LV2 plugin and UI);
- `setBfree`: the same engine headless, JACK audio, JACK or ALSA sequencer MIDI, configured on the command line;
- `x42-whirl`: the rotary speaker alone, JACK program with GUI;
- LV2: `b_synth` (the organ, with GUI), `b_whirl` (rotary speaker, simple and extended, with GUI), and the organ's
  overdrive, reverb and chorus/vibrato as their own plugins (`b_overdrive`, `b_reverb`, `b_chorato`);
- configurations and programs in /usr/share/setBfree, man pages, our desktop entries.

## Source

Release 0.8.17 (the latest tag, v0.8.17), the GitHub tag archive. At this tag robtk (x42's widget toolkit, exported
v0.8.8) and pugl are plain directories in the repository, not submodules: nothing else to fetch.

## Source change (patches/jack-connect-physical-ports.patch, ours)

The headless `setBfree` connected its outputs by default to the ports matching the regular expression
"system:playback_", jackd's names for the sound card. PipeWire's JACK ports carry the device's name ("Built-in Audio
Analog Stereo:playback_FL"), so nothing matched: the organ played to no output. With the patch, when no
`jack.connect` is given it asks JACK for the physical playback ports (`JackPortIsPhysical`; PipeWire's libjack lists
the default sink's first). A `jack.connect` regular expression, `jack.out.left/right` and an empty `jack.connect`
(no connection) behave as before; the option's help text and the man page say so. Not sent upstream (we do not file
upstream; the maintainer may).

## Decisions

- The GUI programs use robtk's jackwrap, which connects nothing unless built with JACK_AUTOCONNECT (default 0):
  built with `-DJACK_AUTOCONNECT=2`, the audio outputs to the physical playback ports (the default sink), not the
  inputs and not MIDI, as in the x42-plugins recipe (the user, 2027-01-01). So `setBfreeUI` and `x42-whirl` play on
  the desktop's default output when started; x42-whirl's inputs are left for the user to connect (no microphone into
  the speakers). `-C` turns it off.
- `VERSION=0.8.17` is passed: without .git upstream falls back to EXPORTED_VERSION in the Makefile, still 0.8.13,
  which the program prints and the LV2 plugins' minor/micro versions derive from.
- `INSTALL_EXTRA_LV2=yes`: the overdrive, reverb and chorus/vibrato as separate plugins (upstream builds them but
  installs them only on request).
- `ENABLE_ALSA=yes`: the headless organ's ALSA sequencer input (`midi.driver=alsa`); JACK MIDI stays its default.
- Not built: the convolution (impulse-response) Leslie of the headless organ (`ENABLE_CONVOLUTION`): it requires
  zita-convolver 3 (`#error` otherwise) and packages/z/zita-convolver is 4.0.3, whose API changed (set_density and
  configure()). Porting it is a source change nobody has tested; upstream's default is off too. Maintainer's call.
  `jboverdrive` (a JACK test program for the overdrive, OVERDRIVEJACK) is not built either: upstream's default, a
  developer tool that connects only to ports named on its command line.
- CPU flags: `OPTIMIZATIONS` replaces upstream's `-msse -msse2 -mfpmath=sse -O3` (our CFLAGS decide); the math flags
  are kept (`-ffast-math -fno-finite-math-only -fomit-frame-pointer`), as in the x42-plugins recipe. STRIP=true: the
  packager strips.
- The GUI's font: `FONTFILE` is checked at build time and its path compiled in; upstream wants Bitstream Vera Bold,
  here DejaVu Sans Bold (Vera extended), as in the x42-plugins recipe. fonts-dejavu is a builddep and a rundep.
- Upstream installs no desktop entries (Arch writes its own with gendesk): files/setBfree.desktop (setBfreeUI) and
  files/x42-whirl.desktop are ours, with audio-x-generic as icon (the repository has only .ico/.icns, not in the tag
  archive). Categories AudioVideo;Audio; (and Midi for the organ).
- No check: no test suite. test.toml checks the version, runs a sine through the reverb plugin in ffmpeg (done with
  the scratch build on the host: max_volume -19.8 dB) and loads the LV2 organ and rotary speaker in Carla's plugin
  scanner (no offline render: the programs are JACK clients).

## Default audio

- `setBfreeUI`, `x42-whirl`: JACK (PipeWire's libjack.so.0, it never starts jackd), outputs to the default sink (see
  above). The organ's MIDI input is not connected (the user connects a keyboard).
- `setBfree`: JACK only, outputs to the physical playback ports after the patch; MIDI from `midi.port` if given.
- The plugins' audio is routed by their host.

Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.setBfree.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla instruments), `org.zrythm.Zrythm` (Gjallar loads LV2),
`org.rncbc.qtractor`, and `org.audacityteam.Audacity` and `org.audacityteam.Audacity3` for the effects (rotary
speaker, overdrive, reverb, chorus/vibrato; both load LV2 effects).

## Checked

In a scratch copy on the host, with the patch, against a sysroot made of the repository's -devel packages: `make`
built the headless organ and all five LV2 plugins with clang and musl. ftgl and zita-convolver are not in the
repository yet: the organ GUI (b_synth/ui.c) and setBfreeUI's jackwrap pass `-fsyntax-only` against ftgl 2.4.0's
headers; the whirl GUI and x42-whirl compiled (only the link failed, on sysroot library paths). The convolution code
fails against zita-convolver 4 (the `#error` above). Not checked: the links of the GUI programs, anything at run
time.

## Licences

- setBfree, robtk (robtk/, from x42/robtk): GPL-2.0-or-later (COPYING; robtk's sources carry the same notice).
- pugl (pugl/, David Robillard): ISC.
- The Leslie impulse responses (b_conv/ir, CC-BY-SA-3.0 US) are not installed (convolution not built).

## History (newest first)

- 0.8.17 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
