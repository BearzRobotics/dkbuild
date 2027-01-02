# qtractor

Qtractor (Rui Nuno Capela, rncbc, the author of Qsynth and the Vee One synths): an audio/MIDI multi-track sequencer,
a DAW for JACK audio and the ALSA MIDI sequencer, with a mixer, audio and MIDI clip editors, time-stretching and
pitch-shifting, and plugin hosting for LV2, VST3, CLAP, VST2, LADSPA and DSSI. Installs the program, the plugin
scanner helper (/usr/lib/qtractor/qtractor_plugin_scan, run by Qtractor to read plugin files in a separate process),
the desktop entry org.rncbc.qtractor, its metainfo, icons, MIME types for sessions, templates and archives, man
pages (en, fr), 11 translations, metronome sounds, a General MIDI instrument file and two palettes.

## Source

Release 1.7.2 (2026-12-29, the latest; GitHub tag v1.7.2, the same release as SourceForge qtractor/1.7.2, whose
tarball is used, as for qsynth). CMake, Qt6 (qtbase with Xml and Network, qtsvg, qttools for the translations).
No test suite.

Bundled in the tarball and used as is (no download at build time, nothing to pin):
- src/vst3: a subset of Steinberg's VST3 SDK 3.8.1 (base, pluginterfaces, public.sdk; MIT since 3.8.0), the hosting
  interfaces Qtractor and its scanner compile in. FenrirOS has no VST3 SDK package (geonkick pins the full SDK as a
  source for building a plugin; a host needs only this subset).
- src/clap: the CLAP 1.2 headers (MIT). No clap package exists; the headers are all a host needs.
- src/vestige: the VeSTige aeffectx.h (GPL-2.0-or-later, from LMMS), a clean-room VST2 header: VST2 plugins load
  without Steinberg's VST2 SDK, whose licence forbids redistribution.
- src/minibpm: Breakfast Quay's MiniBPM (GPL-2.0-or-later), the tempo detector of the Tempo Adjust dialog.
- src/lv2: small LV2 extension headers (ISC: programs, MIDNAM, port-change-request, external UI, atom helpers).

## Build choices

Every hosting option is on (upstream's defaults, named in setup, and checked in build/src/config.h because CMake
turns a part off with only a warning): LADSPA, DSSI, VST2 (VeSTige), VST3 with XCB plugin UIs, CLAP, LV2 through
lilv with atom, worker, state, programs, MIDNAM, presets, patch, time, options, parameters, and the UIs Qtractor
embeds itself (X11, GTK2 through gtk+2, external UIs). Libraries are the system's: lilv (with serd, sord, sratom),
librubberband (the R3 engine), libsamplerate, libsndfile, libvorbis/libogg, libmad, liblo (OSC and NSM), zlib
(zlib-ng-compat, for .qtz archives), libxcb, ALSA, and PipeWire's libjack.

Left at upstream's "off", each for a reason:
- **suil (CONFIG_LIBSUIL)**: suil wraps a plugin UI for the host's toolkit, and it has no Qt6 wrapper (FenrirOS's suil
  0.10.26 is also built without Qt5). In a Qt6 Qtractor it would add "X11" and "Gtk2" entries to the editor-type
  choice that suil cannot open. Qtractor embeds X11 and GTK2 UIs natively (both on), which is what suil would do.
- **aubio (CONFIG_LIBAUBIO)**: marked DEPRECATED upstream and off by default; turning it on replaces the built-in
  MiniBPM (same authors as Rubber Band) as the tempo detector, it adds no feature.
- **GTKMM2 (CONFIG_LV2_UI_GTKMM2)**: only initialises gtkmm 2.4 for the few LV2 UIs written with it; gtkmm 2.4 (with
  glibmm 2.4, cairomm 1.0, pangomm 1.4, atkmm 1.6) is not packaged (docs/audio-plugins.md batch 30 lists gtkmm2.4).
  CMake finds no gtkmm-2.4 and leaves it off; GTK2 UIs themselves load. To package later if a plugin needs it.
- **CONFIG_WAYLAND** ("NOT RECOMMENDED" upstream): without it Qtractor runs under XWayland (QT_QPA_PLATFORM=xcb unless
  set; the desktop entry passes `-platform xcb`), which plugin UI embedding (X11 window IDs) needs.
- CONFIG_XUNIQUE (single instance): off, as upstream.
- CPU: CONFIG_SSE adds `-msse -mfpmath=sse`, both in the x86-64 baseline; `-ffast-math` is upstream's. No -march.

Checked on the host (musl, clang, libc++, -march=x86-64, -std=c++17, -DNDEBUG) with headers from repo/'s -devel
packages and the .ui headers made by the host's uic: qtractor_plugin_scan.cpp, the LV2, VST3, CLAP, VST2, LADSPA
and generic plugin hosts, the audio and MIDI engines, the Tempo Adjust dialog (MiniBPM) and the main window pass
`clang++ -fsyntax-only`. Not checked: the DSSI and GTK2 parts (dssi-devel is not in repo/ yet; glib's headers were not
unpacked) and the other sources.

## Default audio and MIDI

Qtractor is a JACK client (JackNullOption; under PipeWire it runs on pipewire-libs' libjack.so.0). Its connections are
upstream's: the Master bus (Duplex, stereo; also the separate Player and Metronome buses when they are turned on in
Options, off by default) auto-connects (default on) to the physical ports found with `jack_get_ports(..., JackPortIsPhysical | ...)`, not by name. PipeWire's libjack lists
the default sink's and source's ports first, so the Master bus plays to the desktop's default output and records
from the default input with no change. MIDI is the ALSA sequencer (and JACK MIDI); MIDI ports are connected by the
user in Qtractor's Connections window.

**Auto Monitor off** (files/Qtractor.conf, installed as /etc/xdg/rncbc.org/Qtractor.conf; QSettings reads it after the
user's ~/.config/rncbc.org/Qtractor.conf for keys the user has not set, as qsynth's). Upstream's default (Track >
Auto Monitor on) monitors the selected track: with the transport stopped an audio track passes its input bus to its
output bus. The Master bus input is the microphone and its output the speakers, so selecting an audio track would
send the microphone to the speakers (it howls on a laptop), against the maintainer's rule for x42 (2027-01-01: never a
capture input to the speakers). Recording is unchanged (the input stays connected); a track's monitor button or Track >
Auto Monitor turns monitoring on, and Qtractor then saves that in the user's file. It also stops a selected MIDI
track echoing a MIDI keyboard to its instrument until monitoring is turned on. **Maintainer's call**: delete
files/Qtractor.conf and its install line to keep upstream's default. Not tested on a running system.

## Desktop entry (src/appdata/org.rncbc.qtractor.desktop, upstream)

Name=Qtractor, GenericName=Multi-track Sequencer, Exec=qtractor -platform xcb %f,
Categories=Audio;AudioVideo;Midi;Sequencer;X-Multitrack;X-Alsa;X-Jack;Qt;, upstream's
Keywords=Audio;MIDI;Multitrack;Sequencer;DAW;ALSA;JACK;LADSPA;DSSI;VST;VST2;VST3;CLAP;LV2;Qt; and the install step
appends `recording;music;studio;mixer;audio editor;plugins;` (dkde matches desktop Keywords). Its catalog id is
`org.rncbc.qtractor`: the plugin packs' add-ons extend it (samplv1, synthv1, drumkv1, padthv1, qmidiarp).

## Licence

GPL-2.0-or-later (LICENSE; source headers "either version 2 ... or any later version"); the bundled VST3 SDK subset
and CLAP headers are MIT (their licence files installed beside Qtractor's), the LV2 helper headers ISC.

## History (newest first)

- 1.7.2 r1 (2027-01-01, the user: every plugin for the audio apps): written, with every plugin format on and Auto
  Monitor off by default. Not built.
