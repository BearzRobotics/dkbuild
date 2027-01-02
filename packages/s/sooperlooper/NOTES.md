# sooperlooper

SooperLooper (Jesse Chappell): a live looping sampler in the style of hardware loop pedals (Echoplex, Repeater):
record, overdub, multiply, insert, replace, reverse, half speed, several synchronised loops, MIDI bindings (with
presets for common controllers), time-stretch and pitch (rubberband). Pieces: `sooperlooper` (the engine, a JACK
client driven by OSC), `slgui` (the wxWidgets window; it starts an engine when none answers), `slconsole` (a
terminal control) and `slregister` (registers a program for engine updates). RaySession has a client for it
(sooperlooper_nsm).

Source: release v1.7.9 (tag 2023-06-17), the latest; the tag archive (no source asset). Licence: GPL-2.0-or-later
(COPYING; libs/pbd and libs/midi++ are Ardour's old libraries under the same licence).

## Decisions

- The tag archive has no configure: upstream's autogen.sh makes it (it also writes the AM_OPT_FLAGS and
  build-environment macros the configure scripts use, and runs the libraries' autogen.sh). It checks its tools with
  `which`, hence which, gettext and gettext-devel (autopoint) in hostdeps.
- AM_OPT_FLAGS: on x86-64 it adds no CPU flags (-O2 -fomit-frame-pointer -pipe; the -mmmx/-msse branches are for
  i586/i686 and Darwin only). The libraries under libs/ take its CXXFLAGS instead of the environment's (upstream's
  way); the engine and GUI restore the environment's.
- GUI on: wxWidgets 3.2 (GTK 3), as upstream's configure finds it through wx-config.
- **liblo 0.36**: lo_message is now a pointer to an opaque struct, and SooperLooper's OSC handlers declared it
  `void *data`, which C++ does not convert to lo_method_handler (checked: the unchanged control_osc.cpp and
  slconsole.cpp fail `clang++ -fsyntax-only` with "no matching function for call to lo_server_add_method"). A sed
  makes the handlers take `lo_message data` (5 files), as the handler type says. Upstream has not changed since
  2023.
- libc++ and musl: libs/pbd/xml++.cc calls free() and the GUI's loop_control.cpp pthread_create() without
  including <cstdlib> and <pthread.h> (libstdc++ brings them in): added, one sed each. libs/pbd/ftw.cc (an nftw
  replacement built into libpbd.a, used by nothing) includes fts.h, which musl has not: musl-fts-devel gives the
  header; since no code calls it, the object is not linked and libfts is not needed.
- Upstream installs no desktop entry: files/sooperlooper.desktop starts slgui, icon `media-playlist-repeat` from the
  icon theme (upstream has only a favicon and the macOS .icns), with search words. The HTML manual, README and the
  OSC command reference go to /usr/share/doc/sooperlooper.
- Checked: every source of the engine, the GUI, slconsole and libs/ passes `clang++ -std=c++11 -fsyntax-only
  -march=x86-64` against musl, libc++, liblo 0.36, libsigc++ 2, libxml2, wxWidgets 3.2 and PipeWire's JACK
  headers with the patches and the seds (64 files; before the two include seds, xml++.cc and loop_control.cpp
  failed). libs/midi++'s mmctest.cc and miditrace.cc and src/gui/xml++.cpp fail, but the Makefiles do not build
  them. The setup
  step's checks and seds were run on a patched copy. Nothing was built.

## Network

The engine's OSC server (UDP port 9951 or the next free one) listens on every interface (liblo cannot bind one
address) and has no authentication: a message can load a session, save loops to any path the user can write, or
quit the engine. slgui's and slconsole's reply servers also listen. patches/local-osc.patch adds
src/fenriros_local_osc.h (new-session-manager's FenrirOS header with its own variable) and includes it in the
three files that register OSC methods (the setup step checks no other file does): a message from another machine
is dropped unless `SOOPERLOOPER_OSC_ALLOW_REMOTE=1` is in the environment of the engine (and of the GUI, for a GUI
on another machine: `slgui -H host`). Only on a trusted network. Nothing runs until the user starts slgui or the
engine; no service is installed.

## Default audio

The engine is a JACK client (PipeWire's libjack); upstream connects no port. patches/default-output.patch (outputs
only): after jack_activate(), common_out_1 and common_out_2 are connected to the first two physical playback ports
found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)` (PipeWire lists the default sink first; a
mono device gets both), never by system:* names; a port already connected is left, and nothing is connected in an
NSM session (NSM_URL set), which restores its own connections. The inputs (common_in_1/2, the loops' inputs) are
never connected: the looper monitors its input through its outputs, so a connected microphone would reach the
speakers. The user connects an instrument or microphone in a patchbay (qpwgraph). Not tested on a running system.

## History (newest first)

- 1.7.9 r1 (2027-01-01, the user: every plugin for the audio apps): written; OSC from this machine only; common
  outputs to the default output. Not built.
