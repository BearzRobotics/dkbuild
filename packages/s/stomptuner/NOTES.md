# stomptuner

Hermann Meyer's (brummer10, Guitarix) strobe tuner drawn as a stomp box, built with DPF (the DISTRHO Plugin
Framework) and a Cairo UI: LV2 (/usr/lib/lv2/stomptuner.lv2), VST2 (/usr/lib/vst/stomptuner-vst.so), VST3, CLAP and a
standalone JACK program, /usr/bin/stomptuner. Mono input, passed through to the output; a low/high cut in front of
the pitch tracker. Useful for singing practice as well as for guitar and bass (the user, 2027-01-01: every plugin for
the audio apps; voice first).

## Source

v0.5 (2024-06-08) is the newest tag and release; the release has only binaries, so the tag's archive is used. DPF is a
git submodule (no DPF releases exist): pinned at the commit v0.5 records (51edc8b6, 2024-03-01), and DPF's own
submodule pugl at the commit that DPF commit records (e33b2f6b), each as a `source` with its sha256, copied into place
in `setup` as packages/z/zam-plugins does.

## Licences

LICENSE is GPL-3.0-or-later. Some of the plugin's files carry `SPDX-License-Identifier: GPL-2.0 license` headers (the
author's loose form, also used in ToneTwistPlugs); the project's LICENSE file states GPL-3.0-or-later, which is what is
recorded. The bundled zita-resampler 1.1.0 copy (compiled into the plugin with `#include "resampler.cc"`, together
with Guitarix's gx_resampler) is GPL-3.0-or-later; CairoWidgets are 0BSD; DPF is ISC, pugl ISC, DPF's VST2 header
(xaymar-vst2) BSD-3-Clause, the JACK programs' RtAudio/RtMidi fallback MIT. Their licence files are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true CLANG=true SKIP_STRIPPING=true BUILD_AU=false`: NOOPT drops DPF's -msse/-mtune flags
  (our CFLAGS decide, plain -march=x86-64); CLANG skips its compiler probe; AU is macOS-only.
- The bundled zita-resampler is kept: the plugin compiles the .cc files into itself together with gx_resampler, which
  extends it; the system's zita-resampler would not replace that.
- pugl.patch: the top Makefile applies it with `git apply`; it changes only pugl's Windows Cairo backend
  (src/win_cairo.c), so `setup` checks that and creates the flag file instead of applying it.
- The JACK program's native-audio fallback (ALSA, PulseAudio, SDL2; used when no JACK server answers) has its
  libraries as builddeps, as zam-plugins.

## Default audio

DPF's standalone JACK programs connect no ports (DistrhoPluginJACK.cpp has no auto-connect), so the tuner would hear
nothing until the user connects it in qpwgraph. files/dpf-jack-autoconnect.patch (applied to DPF in `setup`, as
DPF is a separate source) adds, after `jackbridge_activate`, an optional connection to the first physical ports with
`jack_get_ports(..., JackPortIsPhysical | ...)`, never by jackd's `system:capture_N`/`system:playback_N` names (see
packages/g/geonkick/NOTES.md). It is compiled only with `FENRIROS_JACK_AUTOCONNECT` defined: bit 1 connects the audio
inputs to the first capture ports, bit 2 the audio outputs to the first playback ports (a mono output to the first
two). stomptuner is built with 1: the input comes from the system's default input (PipeWire's libjack lists the default
source's ports first, cf. guitarix/NOTES.md); the output, the input passed through, is left unconnected, so a
microphone is not played to the speakers. Under jackd the first capture port is system:capture_1, as before. Not tested
on a running system. Inside a host (Ardour, Carla) the host routes the plugin.

## Add-on

files/org.fenriros.plugins.StompTuner.metainfo.xml extends ardour9, carla, lmms, org.audacityteam.Audacity,
org.audacityteam.Audacity3 and org.zrythm.Zrythm, with keywords tuner, pitch, singing, voice.

## History (newest first)

- 0.5 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
