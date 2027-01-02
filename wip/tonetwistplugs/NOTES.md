# tonetwistplugs

Hermann Meyer's (brummer10, Guitarix) guitar pedal models, built with DPF (the DISTRHO Plugin Framework) and a Cairo
UI, in one repository: MetalTone (after the BOSS MT-2 Metal Zone), CollisionDrive (Horizon Devices Precision Drive,
with a noise gate), Rumor (a fuzz), TubeScreamer (Ibanez TS9), ValveCaster (a tube booster) and BoobTube (a tube
preamp/booster). Each as LV2, VST2, VST3, CLAP and a standalone JACK program (/usr/bin/metaltone, ...). It replaces the
separate MetalTone and CollisionDrive repositories. plugins/NewPedal is the author's template and is not built.

## Source

v0.8 (2024-06-08) is the newest tag and release; the release has only binaries, so the tag's archive is used. DPF is a
git submodule (no DPF releases): pinned at the commit v0.8 records (29addec6, 2024-06-01), and DPF's submodule pugl at
the commit that DPF commit records (e33b2f6b), each as a `source` with its sha256, copied into place in `setup` as
packages/z/zam-plugins does.

## Licences: an open question

The repository has no licence file (GitHub shows none). The pedals' own files say `SPDX-License-Identifier:  GPL-2.0
license`; the CairoWidgets and Utils headers 0BSD. "GPL-2.0" is SPDX's deprecated id for GPL-2.0-only, and it is what
is recorded. But every pedal that resamples (MetalTone, CollisionDrive, ...) compiles in the bundled zita-resampler
1.1.0 (`#include "resampler.cc"`), which is GPL-3.0-or-later, and GPL-2.0-only code cannot be combined with GPL-3.0
code. The author's StompTuner uses the same "GPL-2.0 license" headers with a GPL-3.0-or-later LICENSE file, so the
headers are probably loose wording for "GPL", not a deliberate "only"; that is a guess. docs/audio-plugins.md lists
ToneTwistPlugs under "Licence doubts" (licence only in SPDX headers): this recipe is written so it is ready, but the
maintainer decides before it is built or published (asking upstream for a LICENSE file would settle it).
DPF is ISC, pugl ISC, DPF's VST2 header (xaymar-vst2) BSD-3-Clause, the JACK programs' RtAudio/RtMidi fallback MIT;
their licence files are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true CLANG=true SKIP_STRIPPING=true BUILD_AU=false`: NOOPT drops DPF's -msse/-mtune flags
  (our CFLAGS decide, plain -march=x86-64); CLANG skips its compiler probe; AU is macOS-only.
- pugl.patch (the same file as StompTuner's): the top Makefile applies it with `git apply`; it changes only pugl's
  Windows Cairo backend (src/win_cairo.c), so `setup` checks that and creates the flag file instead.
- The JACK programs' native-audio fallback (ALSA, PulseAudio, SDL2) has its libraries as builddeps, as zam-plugins.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (the same as stomptuner's; applied
to DPF in `setup`) adds an optional connection to the first physical ports, found with
`jack_get_ports(..., JackPortIsPhysical | ...)`, never by jackd's `system:playback_N` names (packages/g/geonkick). It is
compiled only with `FENRIROS_JACK_AUTOCONNECT` defined: bit 1 connects the audio inputs to the first capture ports,
bit 2 the audio outputs to the first playback ports (a mono output to the first two). The pedals are built with 2:
their mono output plays to the system's default output (PipeWire's libjack lists the default sink's ports first,
cf. guitarix/NOTES.md); the input is left for the user to connect (the guitar interface), as the x42 programs do (the
user, 2027-01-01: not the microphone, so an effect does not feed it to the speakers and howl). Not tested on a running
system. Inside a host the host routes the plugins.

## Add-on

files/org.fenriros.plugins.ToneTwistPlugs.metainfo.xml extends ardour9, carla, lmms, org.audacityteam.Audacity,
org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 0.8 r1 (2027-01-01, the user: every plugin for the audio apps): written; the licence question above is open. Not
  built.
