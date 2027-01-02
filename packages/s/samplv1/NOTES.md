# samplv1

samplv1: an old-school polyphonic sampler synthesizer (one sample played across the keyboard, with loop points, filters, envelopes, LFOs, a pitch shifter and stereo effects), by Rui Nuno Capela (rncbc, the author of Qsynth, QjackCtl and Qtractor), one of his four "Vee One" instruments
(samplv1, synthv1, drumkv1, padthv1; same code layout, same build). Built here: the LV2 plugin
(/usr/lib/lv2/samplv1.lv2, URI http://samplv1.sourceforge.net/lv2, with its Qt6 X11 and external UIs in the same binary) and
the JACK standalone program `samplv1_jack` (desktop entry org.rncbc.samplv1, metainfo, icons, MIME type for .samplv1 presets,
man pages en/fr, colour palettes), and the factory presets in /usr/share/samplv1/preset (29 presets with their Ogg samples).

## Source

Release 1.5.3 (2026-12-16, the latest; GitHub tag v1.5.3, the same release as SourceForge samplv1/1.5.3, whose tarball is
used, as for qsynth). CMake, Qt6 (qtbase with Xml, qtsvg). Libraries: libsndfile, librubberband and FFTW (fftw3f) for the pitch shifter, liblo (NSM), ALSA, JACK (PipeWire), LV2. No test suite.

## Build choices

- All options are upstream's defaults (Qt6, JACK standalone with JACK MIDI, ALSA MIDI, JACK session and NSM through
  liblo; LV2 with X11, external, idle/show/resize UI, programs, patch, port-event, state free-path and
  port-change-request support); the setup step names them and checks build/src/config.h, since CMake turns a part off
  without an error when its library is missing.
- CPU: no -march/-m flags upstream; `-ffast-math` (upstream's, on everything) is kept: it does not raise the
  instruction set, and the DSP is written for it.
- Upstream strips the LV2 .so in a POST_BUILD step (`strip`, llvm-objcopy here); left as is.
- The internal libraries (libsamplv1.a, libsamplv1_ui.a) are static archives linked into the plugin and the program, not
  installed: no -devel.
- Checked on the host (musl, clang, libc++, -march=x86-64, -std=c++17, -DNDEBUG) with the Qt6, JACK, ALSA, LV2 and
  other headers taken from repo/'s -devel packages and the .ui headers made by the host's uic: every .cpp in src/
  (the patched samplv1_jack.cpp included) passes `clang++ -fsyntax-only`. No glibc-only calls found.

## Default audio (standalone)

`samplv1_jack` is a JACK client (JackNullOption; under PipeWire it runs on pipewire-libs' libjack.so.0 and never starts
jackd). It has two audio outputs (out_1, out_2), two audio inputs (in_1, in_2, for its effects chain) and a MIDI input
on both JACK (in) and the ALSA sequencer. Upstream makes **no connections at all**, so it starts silent until the user
connects it in qpwgraph or Carla. patches/jack-connect-outputs.patch (the user, 2027-01-01: apps use the default audio
output) adds `connect_outputs()`, called when the client is activated: it looks up the physical playback ports with
`jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsInput)` and connects out_1 to the first
and out_2 to the second (the first again on a mono device). PipeWire's libjack lists the default sink's ports first
(pipewire-jack port_compare_func, cf. guitarix/NOTES.md), so it plays to the desktop's default output; under jackd the
ports are system:playback_1/2. No port names are written in the code.

- **Outputs only** (the maintainer's decision for x42-plugins, 2027-01-01): the audio inputs are not connected, so a
  microphone is never passed through the effects to the speakers. MIDI is not connected either (upstream's behaviour,
  kept as the smallest change): the window's on-screen keyboard plays it, and a MIDI keyboard or sequencer is
  connected by the user.
- Not under NSM (`NSM_URL` set): a session manager restores the session's own connections. Not when an output is
  already connected (a JACK session restore, or after the 3-minute watchdog reopens the client).
- Not tested on a running system.

The plugin's audio and MIDI are routed by its host.

## Desktop entry (src/appdata/org.rncbc.samplv1.desktop, upstream)

Exec=samplv1_jack %f, Categories=Audio;AudioVideo;Midi;X-Alsa;X-Jack;Qt;, X-NSM-Capable. The install step appends search
words to its Keywords line (dkde matches desktop Keywords). The program runs on the session's Qt platform (Wayland or
X11; upstream's desktop entry does not force xcb for the Vee One programs).

## AppStream add-on (files/org.fenriros.lv2.samplv1.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (LV2 through its Carla instruments), `org.zrythm.Zrythm` (Gjallar) and
`org.rncbc.qtractor` (Qtractor hosts LV2). Not Audacity: an instrument, and Audacity loads effects (as drumgizmo's
add-on). The standalone program is its own entry through upstream's metainfo (org.rncbc.samplv1).

## Licence

GPL-2.0-or-later (LICENSE; source headers "either version 2 ... or any later version"; metainfo GPL-2.0+). The factory
presets and their samples are CC0-1.0 (src/preset/LICENSE, installed as preset-LICENSE; upstream's preset
README requires CC0 for every preset and sample).

## History (newest first)

- 1.5.3 r1 (2027-01-01, the user: every plugin for the audio apps): written, with the standalone's outputs connected
  to the default playback device. Not built.
