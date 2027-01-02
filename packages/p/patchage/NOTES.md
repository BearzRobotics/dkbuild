# patchage

Patchage (David Robillard): a patch bay. It shows the programs' audio and MIDI ports as boxes on a canvas (Ganv) and
connects or disconnects them by dragging, for JACK (here PipeWire's JACK: the whole PipeWire audio/MIDI graph) and
ALSA sequencer MIDI ports. Arranges the graph automatically (Graphviz or a force-directed "sprung" layout), shows DSP
load and lets the JACK buffer size be changed.

## Source

Release 1.0.10 (2022-09-10, the latest; download.drobilla.net). It carries `subprojects/fmt`, a cut-down header-only
fmt 9.0.0; nothing is downloaded at build time.

## Decisions

- **JACK through libjack** (PipeWire's, `pipewire-devel`'s jack.pc): `-Djack=enabled`. `-Djack_dbus=disabled`:
  meson.build only uses its jackdbus driver when there is no libjack, and PipeWire has no jackdbus service, so the
  option would only add a dependency on dbus-glib that the program never uses.
- **ALSA sequencer** on (`-Dalsa=enabled`).
- **fmt**: meson.build accepts fmt >= 9.0.0 and <= 10.0.0; the tree's fmt is 12.2.1, so meson uses the bundled
  9.0.0 (header-only, `FMT_HEADER_ONLY`), as Arch's build does. Not changed to the system fmt: fmt 10 and later changed
  formatting of some types, and upstream never tested against them.
- Translations (de, fr, ko) need msgfmt: `gettext` in hostdeps. At run time musl's libc has gettext.
- Desktop search words added (patchbay, routing, connections, pipewire, audio), as the friture recipe does.
- Tests: upstream only has REUSE and release-metadata lints, run when those tools exist (`!check`). test.toml
  checks the files it loads at start: GTK 2 is initialised before the options are read, so without a display not even
  `--help` runs.

## Default audio: it connects nothing by itself (verified in the source, 2027-01-02)

- JACK: `JackLibDriver` registers no ports of its own; `jack_connect`/`jack_disconnect` are called only from
  `Reactor` for `ConnectPorts`/`DisconnectPorts` actions, which the canvas sends when the user drags a connection
  (Canvas.cpp `on_connect`/`on_disconnect`) or picks disconnect in a menu. At start it attaches as a client
  (`attach(true)`: it may ask for a JACK server to be started, which PipeWire's libjack never does; the canvas then
  shows PipeWire's graph).
- ALSA: it creates one port of its own ("System Announcement Receiver", `SND_SEQ_PORT_CAP_NO_EXPORT`) and subscribes
  it to the sequencer's system announce port, to learn about new clients; that is notification, not a MIDI
  connection. `snd_seq_subscribe_port` is otherwise called only from `AlsaDriver::connect`, i.e. on a user action.

## Checked without a build (2027-01-02)

`clang++ -std=c++17 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of every source meson builds here (all of
src/ except JackDbusDriver.cpp and the stubs), with the bundled fmt, ganv 1.8.2's headers, gtkmm 2.24.5's headers
(from its tarball; gtkmm2.4 is not built yet), JACK headers from pipewire-devel and ALSA/GTK 2/*mm from repo/: no
errors. Not checked: linking, running.

## Licences

- Patchage: GPL-3.0-or-later (COPYING). Icons: CC-BY-SA-4.0 OR GPL-3.0-or-later (.reuse/dep5); build files
  0BSD OR GPL-3.0-or-later. Installed: COPYING, LICENSES/*.
- Bundled fmt 9.0.0 (compiled in): MIT with the optional exception for binary distribution (format.h's header,
  installed as fmt-LICENSE).

## History (newest first)

- 1.0.10 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
