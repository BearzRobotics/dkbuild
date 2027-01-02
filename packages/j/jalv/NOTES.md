# jalv

Jalv (David Robillard): a minimal LV2 host that runs one plugin and exposes its ports as a JACK client, so a plugin
becomes a program. Built here: the console host `jalv`, the GTK 3 front end `jalv.gtk3` (the desktop entry, with a
plugin chooser when started without a plugin) and the Qt 6 front end `jalv.qt6`, the internal JACK client
/usr/lib/jack/jalv.so, man pages, icons and the AppStream metainfo (`net.drobilla.jalv`).

Source: release 1.10.0 (2026-06-11, the latest), download.drobilla.net. Licence: ISC for the code (COPYING), 0BSD
for the build files and the metainfo (LICENSES/0BSD.txt).

## Decisions

- Backend: JACK (`-Djack=enabled`, PipeWire's jack.pc from pipewire-devel); the PortAudio backend is the
  alternative, one or the other. PipeWire's libjack is the default audio path on FenrirOS.
- Plugin UIs come through suil (`-Dsuil=enabled`). The tree's suil is built with its X11-in-GTK 3 wrapper only (it
  has no Qt 6 wrappers at all), so plugin X11 UIs (most LV2 UIs) embed in `jalv.gtk3`; `jalv.qt6` shows the generic
  controls, or a plugin's own Qt UI. The desktop entry starts `jalv.gtk3` (upstream's choice).
- Qt 5 front end (`jalv.qt5`) not built: Qt 5 is end of life (May 2025) and jalv.qt6 is the same program on Qt 6.
- The internal client jalv.so loads into jackd (`jack_load`); PipeWire's libjack does not load internal clients, so
  it is only of use under jackd. Kept, as upstream installs it.
- Tests: `-Dtests=enabled` builds the one unit test (test_symap); the lint tests need `-Dlint=true`, off.
- No library: nothing to ship as -static.
- Checked: `clang -std=c99 -march=x86-64 -fsyntax-only -Wall -Wextra` passes on every C source of the console program
  and the JACK backend (patched), `clang -std=c99 -fsyntax-only` on the GTK 3 front end's sources, and `clang++ -std=c++17` on
  src/qt/jalv_qt.cpp, against the repository's lilv, suil, serd, sord, sratom, zix, lv2, pipewire (JACK), GTK 3.24 and
  Qt 6.12 headers. Nothing was built.

## Default audio

jalv is a JACK client (`jack_client_open` without JackNoStartServer: under jackd it would start one; under
PipeWire libjack talks to the running PipeWire). Upstream connects no port at all: the plugin's ports wait for the
user. patches/jack-default-output.patch connects, in `jalv_backend_activate` after `jack_activate`, the plugin's audio
output ports to the first two physical playback ports found with `jack_get_ports(..., JackPortIsPhysical |
JackPortIsInput)`: output k to port k mod 2; a plugin with one audio output to both (the first port alone on a mono
device). PipeWire's libjack lists the default sink's ports first, so a synthesizer run in jalv plays on the desktop's
default output (the user, 2027-01-01: apps use the default audio output); under jackd these are
system:playback_1/2. Audio inputs, CV ports and MIDI ports are not connected (outputs only, as for x42's JACK
programs and zita-at1): an effect with a microphone straight to the speakers howls. The user connects inputs and MIDI
in qpwgraph, Carla or Patchance. Sessions (RaySession, NSM's jackpatch) restore their own connections on top. Not
tested on a running system.

## As a host for add-ons

Its desktop file is jalv.desktop, so its catalog id is `jalv` (AppStream id `net.drobilla.jalv`). LV2 add-ons may
list it in `<extends>`; no other recipe was changed.

## History (newest first)

- 1.10.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, with jack-default-output.patch
  (outputs only). Not built.
