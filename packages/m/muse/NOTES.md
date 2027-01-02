# muse

MusE is a MIDI/audio sequencer and recorder (a DAW): arranger, piano roll, drum and score editors, wave editor,
mixer, MIDI instruments defined by .idf files, and its own soft synths (DeicsOnze, the FluidSynth soundfont player,
Organ, SimpleDrums, VAM). It hosts LV2 (with GTK2, X11 and external UIs), DSSI, LADSPA and Linux VST2 plugins.
Audio through JACK (PipeWire's libjack here) or RtAudio; MIDI through ALSA or JACK. The program is `muse5`;
`grepmidi5` prints the text events of MIDI files. Catalog id: **io.github.muse_sequencer.Muse** (its desktop entry and
AppStream file).

Version 5.0.0 (2026-12-07) is the first release on GitHub with a source tarball (`muse-5.0.tar.gz`); the others
there are AppImages marked pre-release.

## Build

CMake, Qt 6. Built (upstream's defaults, named in the recipe): ALSA, RtAudio, OSC with DSSI, LADSPA with lrdf
metadata, LV2 with GTK2 UIs (gtkmm2.4), native VST2 through the VeSTige header (no Steinberg SDK), FluidSynth,
RubberBand time stretching, MIDNAM, libinstpatch (soundfont details), the Python bridge. The setup step checks that
config.h has each of them, since CMake drops a part with only a message when its library is missing.

Left out, with reasons:

- **LASH** (`-DENABLE_LASH=OFF`): the LASH session handler has been unmaintained for over a decade and is not
  packaged; LADISH, its successor, is not packaged either. MusE has no NSM support. Nothing else in the tree uses
  LASH.
- **Wayland** (`-DENABLE_WAYLAND=OFF`, upstream's default): upstream marks it "NOT RECOMMENDED". Without it MusE
  sets `QT_QPA_PLATFORM=xcb` unless the user set one, and runs through XWayland; its plugin UIs (LV2 X11 and GTK2,
  VST2) are X11 windows.

The internal modules (`/usr/lib/muse-5.0/modules`) are private shared libraries of the program, not a library
others link: there is no -static to ship.

## Network

- **OSC** (DSSI plugin interfaces): MusE starts a liblo OSC server (UDP, a free port) at start-up, so that DSSI
  plugin GUIs (separate processes) can talk to it. liblo listens on every interface and the OSC methods have no
  authentication: a message from the network could change plugin controls, programs and configure keys.
  patches/local-osc.patch wraps the method registration in muse/osc.cpp with the same filter new-session-manager
  uses here (fenriros_local_osc.h): a message is acted on only when it comes from loopback or from an address of this
  machine. `MUSE_OSC_ALLOW_REMOTE=1` in the environment restores upstream's behaviour. The GUIs MusE starts run on the
  same machine and are not affected.
- **Python bridge**: built (PYTHON_SUPPORT, checked in setup), but it runs only when MusE is started with `-y`.
  share/pybridge/museplauncher.py then looks for a Pyro5 name server (`locate_ns`: localhost first, then a UDP
  broadcast query on the local network, Pyro5's default), starts its own when none answers, and starts a Pyro5
  daemon exposing the `muse` object. With no `--pyro-ns-host`/`--pyro-daemon-host` option it passes `host=None`, so
  Pyro5 binds its default, localhost (python-pyro5's NOTES.md: checked, `::1`, and no broadcast responder for a
  name server on loopback); any local user can then call the bridge. python-pyro5 (with python-serpent) is in
  rundeps. Upstream's CMake does not check for Pyro5 ("TODO Check for Pyro5?"); it is needed only at run time.

Nothing is started at install: no service, no autostart.

## Default audio

The default audio backend is JACK (PipeWire's libjack); MusE falls back to RtAudio with PulseAudio when JACK is not
there, and RtAudio opens the default input and output devices.

A new song is made from `templates/default.med`, whose output track routes to jackd's port names
`system:playback_1` and `system:playback_2`. PipeWire's JACK has no ports by those names, so upstream's new song would
be silent there. patches/jack-physical-ports.patch changes one function, `JackAudioDevice::findPort`: when no port has
the name asked for and it is `system:playback_N`, it returns the N-th physical playback port
(`jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)`; PipeWire lists the default sink's ports first, as
guitarix and geonkick rely on here); on a mono device `system:playback_2` also takes the one port. Under jackd the names
exist and nothing changes. Songs saved with real PipeWire port names keep them.

`system:capture_N` is deliberately not mapped: the default template has no input, and the recording templates
(`audio.med` with its input track muted, `monorecord.med` with a record-armed track fed from `system:capture_1`) are
what the user picks to record. Under PipeWire their capture routes stay unconnected until the user connects an input
in MusE's routing menu, so nothing from the microphone reaches the speakers unasked. Under jackd upstream's names
apply: `monorecord.med` connects capture_1 to a record-armed track, which MusE monitors to the output (this is
upstream's recording template, chosen by the user; not changed). Not tested on a running system.

## Desktop entry

Upstream's io.github.muse_sequencer.Muse.desktop lists `application/xml` in MimeType, which would offer MusE (and
possibly make it the default) for every XML file; it is removed, leaving `audio/midi` and `application/x-muse` (its
songs, described in muse.xml). Search words are appended to its Keywords: sequencer, recording, music, studio, mixer,
synthesizer.

## Licences

COPYING: GPL-2.0-or-later, as the source headers say. Three files of the switch widget (muse/widgets/switch*) are
GPL-3.0-or-later. muse/libdivide.h is under zlib or the Boost Software License, the user's choice
(libdivide_LICENSE). Public domain: the Freeverb plugin (plugins/freeverb), muse/poll.h and the LV2 extension
headers lv2extui.h and lv2extprg.h. vestige/aeffectx.h is GPL-2.0-or-later. COPYING and libdivide_LICENSE are
installed under /usr/share/licenses/muse; upstream also installs them with its READMEs under
/usr/share/doc/muse-5.0.

## Checks done while writing

The patches apply to the release tarball, and the
setup step's checks and the desktop-entry seds were run on a patched copy. The two patched files (muse/osc.cpp,
muse/driver/jack.cpp) pass `clang++ -fsyntax-only` (C++17, x86-64, libc++, musl, Qt 6 headers). Of the 373 C++ sources,
281 pass with a flat include path; the other 92 fail only because of that path (MusE has 19 header names in
several directories, e.g. utils.h, posedit.h, and the check lacked GL, GTK2, raptor and generated ui headers) or
are files CMake does not build (al/dspSSE.cpp, awl/pos*); none fails on a libc++ or musl symbol. Nothing was
built.

## History (newest first)

- 5.0.0 r1 (2027-01-02): python-pyro5 added to rundeps for the Python bridge (python-pyro5 and python-serpent
  written). Not built, so the release stays 1.
- 5.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
