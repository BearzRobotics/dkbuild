# qmidiarp

QMidiArp (Frank Kober, with Nedko Arnaudov and Guido Scholz; emuse on SourceForge and GitHub): a MIDI arpeggiator,
step sequencer and MIDI LFO. It works on MIDI only: it takes notes from a keyboard or sequencer and sends arpeggios,
sequences and controller waves on to a synthesizer; it makes no sound itself. Built here: the program `qmidiarp`
(JACK MIDI by default, `--alsa` for the ALSA sequencer; desktop entry qmidiarp, metainfo, icon, man pages en/de/fr,
4 translations, 5 example sessions in /usr/share/qmidiarp/examples) and three LV2 plugins with Qt and RobTk (OpenGL)
UIs: qmidiarp_arp.lv2 (with 13 arpeggio pattern presets), qmidiarp_lfo.lv2 and qmidiarp_seq.lv2 (URIs
https://git.code.sf.net/p/qmidiarp/{arp,lfo,seq}).

## Source

Release 0.7.5 (2026-08-11, the latest; GitHub tag qmidiarp-0.7.5 of emuse/qmidiarp; the SourceForge release tarball
qmidiarp/0.7.5/qmidiarp-0.7.5.tar.bz2 is used, since it includes the robtk submodule the tag archive leaves empty).
CMake (upstream also ships autotools; CMake is its newer build and the one with Qt6 as default). Qt6 (qtbase with
Xml; qttools for lrelease), JACK (PipeWire), ALSA, liblo (NSM), LV2; cairo, pango, GLU, GL (libglvnd) and X11 for the
RobTk UIs. No test suite.

## Build choices

- The tarball carries upstream's autotools leftovers from building the RobTk UIs: libtool objects robtk/*.lo,
  robtk/pugl/*.lo and three compiled robtk/pugl/.libs/*.o files. CMake does not link them, but they are removed in
  setup (a test proves no .o/.lo/.so is left), so nothing prebuilt is in the package's build.
- All of upstream's parts on (defaults): program with JACK MIDI, ALSA MIDI and NSM; LV2 plugins, Qt UIs and RobTk UIs.
  Translations and examples are off by default upstream and turned on here (lrelease from qt6-qttools). The setup
  step checks build/src/config.h, the install step the nine LV2 .so files.
- CPU: no -march/-m flags upstream. C++11 (upstream's CXX_STANDARD).
- Upstream strips the program and the plugins in POST_BUILD steps (`strip`, llvm-objcopy here); left as is.
- Checked on the host (musl, clang, libc++, -march=x86-64) with headers from repo/'s -devel packages: the LV2 DSP
  sources (midiarp_lv2, midilfo_lv2, midiseq_lv2, midiworker, midiarp; -std=c++11) and the program's JACK and ALSA
  drivers, engine and main (-std=c++17, which Qt6 raises the target to) pass `clang++ -fsyntax-only`. Not checked:
  the Qt widgets and the RobTk (cairo, pango, GL) UIs.

## Default audio and MIDI

No audio at all. The program makes JACK MIDI ports (in, out 1..N; `-p` sets N, default 2) under PipeWire's libjack,
or ALSA sequencer ports with `--alsa`, and connects nothing, as upstream: it sits between a keyboard and a synthesizer,
and which ones is the user's choice (qpwgraph, Carla, or the connection window of the host). Nothing to change for
the default audio device. The LV2 plugins take and give MIDI through their host.

## Desktop entry (qmidiarp.desktop, upstream)

Name=QMidiArp, GenericName=Arpeggiator-Sequencer-LFO, Exec=qmidiarp %F, MimeType=application/qma;application/qmax;,
Categories=AudioVideo;X-Sound;Midi;Audio;AudioVideoEditing;X-Jack;X-Midi;, upstream's
Keywords=audio;sound;jackd;midi;arpeggiator; and the install step appends `sequencer;step sequencer;arpeggio;LFO;music;`
(dkde matches desktop Keywords).

## AppStream add-on (files/org.fenriros.lv2.qmidiarp.metainfo.xml)

Extends `ardour9`, `carla`, `org.zrythm.Zrythm` (Gjallar) and `org.rncbc.qtractor`: hosts that chain a MIDI plugin
before an instrument. Not `lmms` (its Carla Rack would need the synthesizer inside the same rack; LMMS itself does not
route plugin MIDI) and not Audacity (no MIDI plugins).

## Licence

GPL-2.0-or-later (COPYING; source headers "either version 2 of the License, or (at your option) any later version";
upstream's metainfo says GPL-2.0). RobTk is GPL-2.0-or-later, its pugl ISC.

## History (newest first)

- 0.7.5 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
