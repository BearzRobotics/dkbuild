# rosegarden

Rosegarden 26.12 ("Mountain Music", 2026-12, the latest release; SourceForge rosegarden/26.12): a MIDI and audio
sequencer with a notation editor, matrix (piano roll) and event editors, LilyPond and MusicXML export, audio
recording and DSSI/LV2/LADSPA plugins. Built with Qt 6 (`-DUSE_QT6=ON`; Qt 5 is still upstream's default). Its
example songs (data/examples, 41 files), the three templates (SATB on 2 or 4 staves, trumpet and piano) and the 234
device/instrument definitions (data/library) are compiled into the program (data.qrc) and shown in File > Open
Example / New from Template, so there is no content pack to add.

Dependencies all packaged; dssi (the DSSI header, which CMake requires) was written for it. Not checked: libc++ and
missing transitive includes (upstream builds with GCC); no other distribution with clang/libc++ packages it
(Chimera has no template). No `-march`/SSE flags, no downloads at build time. LIRC (remote controls) is off by
default upstream and not packaged here.

## Audio and MIDI on FenrirOS

- Audio: JACK only (PipeWire's libjack). It opens its client without JackNoStartServer (QSettings `autostartjack`,
  default true), which with PipeWire's libjack just connects: no jackd. With `connect_default_jack_outputs` and
  `connect_default_jack_inputs` (both default true) it connects "master out L/R" to the first two physical playback
  ports and "record in 1 L/R" to the first physical capture ports (`jack_get_ports(..., JackPortIsPhysical...)`).
  PipeWire's JACK lists the default sink's and source's ports first (pipewire-jack.c port_compare_func), so audio goes
  to and comes from the system's default devices without a change.
- MIDI: the ALSA sequencer. The default studio (data/autoload/autoload.rg) has one "General MIDI Device" for playback
  with no connection; after loading, AlsaDriver::connectSomething() connects it to the first writable sequencer port
  that is not a "through" port, write-only software clients first (AlsaPortCmp). PipeWire's own sequencer ports
  ("PipeWire-System", "PipeWire-RT-Event") lack the SUBS_WRITE capability, so Rosegarden does not list them.
- **MIDI tracks play through Qsynth** (rundep since r1): Rosegarden has no synth of its own for its 16 default MIDI
  tracks; it needs a General MIDI synth on the ALSA sequencer. Qsynth (FluidSynth) is installed with it and, as
  packaged, plays to PipeWire with FluidR3 GM (`/usr/share/soundfonts/default.sf2`, soundfont-fluid) and no
  configuration (qsynth/NOTES.md). **Start Qsynth first**, then Rosegarden: at load (connectSomething, above) the
  General MIDI Device connects to FluidSynth's sequencer port, the first write-only software port. Started the other
  way round it should connect too: FluidSynth's MIDI auto-connect (Qsynth's default) subscribes to Rosegarden's
  readable MIDI_GENERIC output ports when they, or FluidSynth, appear, and Rosegarden takes over a connection it finds
  (AlsaDriver::checkForNewClients); it does not look for a new synth by itself. No autostart: Qsynth is started by
  the user (it has a tray icon). Other ways still work: DSSI/LV2 synths on "Synth plugin" tracks, a hardware synth,
  or `fluidsynth -i -s -a pipewire -m alsa_seq` (loads default.sf2). Not tested on a running system.

## Desktop entry (com.rosegardenmusic.rosegarden.desktop)

- Name=Rosegarden
- GenericName=Sequencer and Notation Editor
- Comment=MIDI and Audio Sequencer and Notation Editor
- Keywords=midi;audio;sequencer;music;notation;score; then `recording;composing;` appended by the recipe
- Categories=AudioVideo;Audio;Midi;Sequencer;X-SuSE-Sequencer;X-Red-Hat-Base;  Icon=rosegarden
- AppStream: rosegarden.appdata.xml (id com.rosegardenmusic.rosegarden), installed in metainfo/ by upstream.

## Licences

- GPL-2.0-or-later: the program (COPYING; source headers "either version 2 ... or any later version").
- The LilyPond feta/parmesan Type 1 fonts in data/fonts (compiled in): GPL, from LilyPond 2.1.0 (data/fonts/README,
  installed as README.fonts).
- src/base/levenshtein.cpp: "distributed under the GNU LGPL license" with no version (LGPL-2.0-or-later).
- src/gui/studio/lv2_external_ui.h: public domain.

## History (newest first)

- 26.12 r1 (2027-01-01, the user: MIDI programs make sound out of the box): qsynth added to rundeps (never
  built, so no release bump). Not built.
- 26.12 r1 (2027-01-01, the user: music apps): written, with dssi. Not built.
