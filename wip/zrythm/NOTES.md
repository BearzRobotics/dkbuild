# zrythm

Zrythm (Alexandros Theodotou): a digital audio workstation: audio and MIDI tracks, recording, piano roll, automation,
a mixer, LV2/CLAP/VST3/VST2/LADSPA/DSSI plugins (hosted through Carla), GTK 4 and libadwaita. Meson build.

## Why this recipe is in wip/ (2027-01-01)

**Blocked on Carla.** Zrythm 1.0.0 (2024-11-21, the latest stable release; the 2.0.0 tags up to alpha.10 of
2026-11-30 are pre-releases) requires `carla-host-plugin >= 2.6.0` (meson.build: `required: true`), and calls
Carla's plugin-discovery API (`carla_plugin_discovery_start/idle/stop`, src/plugins/carla_discovery.c) without an
`#ifdef`. That API exists only on Carla's main branch (source/backend/CarlaUtils.h there; version string
"2.6.0-alpha1"); the latest Carla release, 2.5.10 (2025-07-31, packages/c/carla), has neither. Carla 2.6.0 has not
been released. Nixpkgs builds zrythm 1.0.0 against a Carla git snapshot (commit 948991d7, 2024-04-26) for the same
reason ("found 2.5.6 but need: '>=2.6.0'").

Options for the maintainer: (a) opt Carla into a git snapshot of its main branch (it would replace 2.5.10 for
every user of carla, or be a separate `carla-git` that conflicts with it); (b) wait for Carla 2.6.0; (c) leave Zrythm
out. Nothing here was changed to work around it. When Carla >= 2.6 is in packages/, move this directory to
packages/z/zrythm.

**Trademark (needs the maintainer's decision).** Zrythm's licence is AGPL-3.0-or-later with additional terms under
section 7 (LICENSES/LicenseRef-ZrythmLicense.txt, TRADEMARKS.md): unaltered copies may be distributed under the name
Zrythm; altered copies may keep the name and logo only when the changes solely port it to an FSF-approved
distribution, Debian, Fedora, FreeBSD or Arch, or fix a bug upstream or a CVE has acknowledged. FenrirOS is none of
these, and this recipe changes the source (the two seds below) and the installed desktop file (Keywords). So, to
ship it under the name Zrythm, either ask upstream (trademarks@zrythm.org) for permission, or build it renamed:
upstream provides `-Dprogram_name=NAME` and `-Dcustom_logo_and_splash=true` (with our own logo and splash files) for
exactly this. Not decided here.

## Dependencies (checked against packages/ on 2027-01-01)

All from the tree: gtk4, libadwaita (>= 1.5), gtksourceview5, lilv/serd/sord/sratom/lv2, zix, yyjson, xxhash, zstd,
libsndfile (>= 1.0.29 for Opus), soxr, fftw (with the separate fftw3_threads/fftw3f_threads libraries, found by
meson's find_library), rubberband, chromaprint, vamp-plugin-sdk, pcre2, libepoxy, graphene, curl, dbus,
libbacktrace, boost (headers, for the bundled LV2 plugins), pipewire (jack.pc and libjack), libpulse, alsa-lib,
sdl2-compat, guile (generates the GSettings schema at configure time), help2man and flex (man page and shell
completions). Written with it: libcyaml (upstream 1.4.2; Zrythm's wrap points at its own fork, which only adds a meson
build), libpanel (upstream GNOME 1.10.4; Zrythm's wrap points at a fork, but Zrythm calls only upstream API), rtaudio
6.0.1 and rtmidi 6.1.0 (meson options `rtaudio`/`rtmidi`, off upstream by default; on here: they carry the ALSA
backends, since Zrythm's own ALSA audio and MIDI backends are `#if 0` in src/dsp/engine.c).

- The subprojects/*.wrap files are never fetched: %meson passes --wrap-mode=nodownload and every dependency is found
  on the system. reproc.wrap is unused by 1.0.0 (only a FIXME mentions it).
- ext/ (kissfft, midilib, qm-dsp, whereami, weakjack, zita-resampler) is bundled in the release and compiled in;
  kissfft is not packaged on its own.
- lsp-dsp-lib (meson option `lsp_dsp`, "auto": SIMD DSP routines) is not packaged as a library of its own; with it
  missing Zrythm uses its plain C routines. Add `lsp-dsp-lib-devel` to builddeps if it becomes a package.
- graphviz (developers' graph export), valgrind, portaudio (marked BROKEN upstream) and libsoundio ("not
  operational") stay off, as upstream's defaults.
- CPU flags: `extra_optimizations` (on by default) adds -ffast-math, -freciprocal-math, -fsingle-precision-constant and
  -mfpmath=sse; no -march: `native_build` (-march=native) is off by default and stays off. Our CFLAGS apply.

## Default audio input and output

Zrythm picks its backends on first start (the greeter calls engine_set_default_backends, src/dsp/engine.c): JACK
audio and JACK MIDI when a JACK server answers, else PulseAudio. On FenrirOS the JACK library is PipeWire's
(pipewire-libs' libjack.so.0), which answers whenever PipeWire runs, so Zrythm uses PipeWire through JACK. Its master
output connects to the first two physical playback ports JACK lists (src/dsp/engine_jack.c, when no device is chosen
in the preferences); PipeWire's JACK lists the ports of the default sink first, as far as known (pipewire-jack sorts
ports by node priority; not verified on a running system). Recording inputs are chosen per track from the system
capture ports. Nothing to change in the package.

## Desktop entry (data/zrythm.desktop.in, installed as org.zrythm.Zrythm.desktop)

- Name=Zrythm (@DESKTOP_ENTRY_NAME@, the program name)
- GenericName=Digital Audio Workstation
- Comment=highly automated and intuitive digital audio workstation
- Keywords=daw;audio;midi;music; (the recipe appends recording;sequencer;mixing;)
- Categories=AudioVideoEditing;Recorder;Music;AudioVideo;Audio;Sequencer;X-Sound;Midi;X-Jack;
- Metainfo: /usr/share/metainfo/org.zrythm.Zrythm.appdata.xml (generated from scripts/gen-appdata-xml.scm).

## Licences

Zrythm itself: LicenseRef-ZrythmLicense (upstream's name for it): AGPL-3.0-or-later with the trademark terms above
as additional terms under AGPL section 7; files showing the logo: LicenseRef-ZrythmLogoLicense (use only under the
trademark policy). The rest, from .reuse/dep5 and the SPDX lines of what is built and installed (checked 2027-01-01;
docs, tests and translations of the manual left out): GPL-2.0-or-later (ext/qm-dsp, ext/midilib's MIDI files and
more), GPL-3.0-or-later (ext/zita-resampler), GPL-3.0-only (the metronome samples, data/samples/klick),
LGPL-3.0-or-later (the generated Faust plugins), LGPL-2.1-or-later (an icon from libadwaita), MIT (ext/midilib,
jam-icons), BSD-3-Clause and LicenseRef-KissfftLicense (ext/kissfft), ISC, Apache-2.0 (icons: IconPark, Material
Design, Carbon, RemixIcon, Unicons), OFL-1.1 (the DSEG14 font), CC0-1.0, CC-BY-2.0, CC-BY-3.0, CC-BY-4.0,
CC-BY-SA-3.0, CC-BY-SA-4.0 (icons), FSFAP (build files). The whole LICENSES/ directory is installed with the package,
with TRADEMARKS.md.

## History (newest first)

- 1.0.0 r1 (2027-01-01, the user: music apps): written, in wip/ because it needs Carla >= 2.6.0 (unreleased). Not built.
