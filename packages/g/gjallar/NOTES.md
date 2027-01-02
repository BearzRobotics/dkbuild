# gjallar

Gjallar is Zrythm 1.0.0 (Alexandros Theodotou) built under another name: a digital audio workstation: audio and MIDI
tracks, recording, piano roll, automation, a mixer, LV2/CLAP/VST3/VST2/LADSPA/DSSI plugins (hosted through Carla),
GTK 4 and libadwaita. Meson build. Named after Gjallarhorn.

## Why it is renamed (2027-01-01, the maintainer's decision)

Zrythm's licence is AGPL-3.0-or-later with additional terms under section 7 (LICENSES/LicenseRef-ZrythmLicense.txt,
TRADEMARKS.md): unaltered copies may be distributed under the name Zrythm; altered copies may keep the name and logo
only when the changes solely port it to an FSF-approved distribution, Debian, Fedora, FreeBSD or Arch, or fix a bug
upstream or a CVE has acknowledged. FenrirOS is none of these and the recipe changes the source, so it is built with
upstream's own rename options, `-Dprogram_name=Gjallar -Dcustom_logo_and_splash=true` (PACKAGING.md, "Trademarks"),
and the policy also forbids "Zrythm" as part of a product name. The policy allows "true factual statements about
Zrythm": the summary says "Zrythm 1.0.0, renamed", and these notes, the homepage and the licence files name it.
References are kept to that.

What the options do by themselves: the binary becomes `gjallar`, the launcher `gjallar_launch` (and `gjallar_gdb`,
`gjallar_valgrind`), PROGRAM_NAME (window title, JACK client name, about/crash texts, exported files' "software" tag)
becomes Gjallar, the desktop file's Name too, and the trademark lines in the welcome dialog and about window are
compiled out. What the setup step adds, because the options miss it (checked in the 1.0.0 source, 2027-01-01):

- **Data directories stay `zrythm`.** meson.build would install to share/gjallar and share/fonts/gjallar, but
  src/zrythm.c hardcodes share/zrythm/{samples,scripts,themes,lv2,templates,gtksourceview-5}, share/fonts/zrythm and
  lib/zrythm, and data/icon-themes/meson.build links icons under share/zrythm. So fontsdir and zrythmdatadir are set
  to `zrythm` (internal paths, not branding). The user's directory stays ~/.local/share/zrythm and the GSettings
  schemas stay org.zrythm.Zrythm.* (src/zrythm.c, and the schema id is the app id). The log domain stays `zrythm`
  too (src/utils/log.c compares it with "zrythm"; the gdb/valgrind helpers set G_MESSAGES_DEBUG=zrythm).
  /usr/share/doc/gjallar would hold the user manual, which is not built.
- **App id and icon names stay** org.zrythm.Zrythm (desktop file, metainfo, MIME file, hicolor icon) and `zrythm`
  (icon in the program's own theme): technical identifiers; changing the app id would change the GSettings schema ids,
  the D-Bus name and the resource paths (/org/zrythm/Zrythm), and users' settings.
- Desktop file: Exec=/usr/bin/gjallar_launch (upstream hardcodes zrythm_launch) and StartupWMClass=gjallar (GTK's
  class is the binary's name).
- Metainfo (scripts/gen-appdata-xml.scm, also read by the about window): name Gjallar, developer "Alexandros
  Theodotou and contributors" (instead of "The Zrythm project", which reads as an endorsement), description "Gjallar
  is ...", keyword Gjallar instead of Zrythm, no project_group, provides binary gjallar_launch.
- Copyright line: upstream writes "The <program name> contributors" for a renamed build, which names the wrong
  authors; it is "Alexandros Theodotou and contributors".
- Man page and completions: gjallar.1, bash `gjallar`, fish `gjallar.fish` (the completion generator takes the
  command from the man page's file name; scripts/gen_completions.sh's glob follows), with Gjallar in its header and
  description.
- English UI strings with the name (15: greeter and welcome pages, window titles, "About", reset-settings dialogs,
  the track-limit message, the update notice) say Gjallar. Their translations no longer match and show in English.
  Left as they are: "Zrythm relies on donations and purchases ..." with its links to zrythm.org and liberapay (true of
  Zrythm, which is who receives them), the startup line "Support this project at https://liberapay.com/Zrythm", the
  MIME comments "Zrythm project"/"Zrythm package" (the file format's name, application/x-zrythm-project), the
  bundled LV2 plugins' author "Zrythm DAW" and their lv2.zrythm.org URIs (identifiers saved in projects), the
  "[Zrythm]" port groups, log messages, and the manual/issue/chat URLs (upstream's; not changed).
- Names other programs show: the PulseAudio client, RtAudio stream, RtMidi ports and Carla's host name and the
  detached panel windows' title use PROGRAM_NAME, as the JACK client already does.
- **Logo.** `custom_logo_and_splash` only marks the build; PACKAGING.md asks for every file in
  data/icon-themes/zrythm-dark/scalable/apps (the LicenseRef-ZrythmLogoLicense files) to be replaced. zrythm.svg (the
  application icon, also installed as hicolor org.zrythm.Zrythm.svg) and zrythm-monochrome.svg (the welcome screen's
  icon) are replaced by files/gjallar.svg and files/gjallar-monochrome.svg: a curved horn with mouthpiece, bands and
  bell, drawn for this package, CC0-1.0 (files/LICENSE-artwork, installed with the licences). The splash files
  (zrythm-splash.svg, zrythm-splash-png.png, zrythm-splash-png.xcf) are used by nothing in 1.0.0 (no source, UI or
  CSS file names them), so they are removed instead of redrawn. The other
  logo files (data/windows/zrythm.ico, doc/user/_static/favicon.ico and z.svg) are only used on Windows and by the
  manual, neither built. The install step checks that the installed icons are ours and no splash/.ico/z.svg file is
  installed. LicenseRef-ZrythmLogoLicense is therefore not in `license`; its text still comes with LICENSES/.

## Carla (2027-01-01)

Zrythm 1.0.0 requires `carla-host-plugin >= 2.6.0` (meson.build: `required: true`) and calls Carla's
plugin-discovery API (`carla_plugin_discovery_start/idle/stop`, src/plugins/carla_discovery.c) without an `#ifdef`;
no Carla release has it. The maintainer opted Carla into a snapshot of its main branch (packages/c/carla,
2.6.0-alpha1, commit 948991d7, as Nixpkgs builds zrythm 1.0.0), which is what this recipe builds against. Gjallar
itself is a release (1.0.0, 2024-11-21; the 2.0.0 tags are pre-releases).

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

Zrythm (so Gjallar) picks its backends on first start (the greeter calls engine_set_default_backends, src/dsp/engine.c): JACK
audio and JACK MIDI when a JACK server answers, else PulseAudio. On FenrirOS the JACK library is PipeWire's
(pipewire-libs' libjack.so.0), which answers whenever PipeWire runs, so it uses PipeWire through JACK. Its master
output connects to the first two physical playback ports JACK lists (src/dsp/engine_jack.c, when no device is chosen
in the preferences); PipeWire's JACK lists the ports of the default sink first, as far as known (pipewire-jack sorts
ports by node priority; not verified on a running system). Recording inputs are chosen per track from the system
capture ports. Nothing to change in the package.

## Desktop entry (data/zrythm.desktop.in, installed as org.zrythm.Zrythm.desktop)

- Name=Gjallar (@DESKTOP_ENTRY_NAME@, the program name); Exec=/usr/bin/gjallar_launch; StartupWMClass=gjallar
- GenericName=Digital Audio Workstation
- Comment=highly automated and intuitive digital audio workstation
- Keywords=daw;audio;midi;music; (the recipe appends recording;sequencer;mixing;)
- Categories=AudioVideoEditing;Recorder;Music;AudioVideo;Audio;Sequencer;X-Sound;Midi;X-Jack;
- Metainfo: /usr/share/metainfo/org.zrythm.Zrythm.appdata.xml (generated from scripts/gen-appdata-xml.scm).

## Licences

Zrythm's code: LicenseRef-ZrythmLicense (upstream's name for it): AGPL-3.0-or-later with the trademark terms above
as additional terms under AGPL section 7; it applies to the renamed build as well. The logo files
(LicenseRef-ZrythmLogoLicense) are not installed (see above); our icons are CC0-1.0. The rest, from .reuse/dep5 and the SPDX lines of what is built and installed (checked 2027-01-01;
docs, tests and translations of the manual left out): GPL-2.0-or-later (ext/qm-dsp, ext/midilib's MIDI files and
more), GPL-3.0-or-later (ext/zita-resampler), GPL-3.0-only (the metronome samples, data/samples/klick),
LGPL-3.0-or-later (the generated Faust plugins), LGPL-2.1-or-later (an icon from libadwaita), MIT (ext/midilib,
jam-icons), BSD-3-Clause and LicenseRef-KissfftLicense (ext/kissfft), ISC, Apache-2.0 (icons: IconPark, Material
Design, Carbon, RemixIcon, Unicons), OFL-1.1 (the DSEG14 font), CC0-1.0, CC-BY-2.0, CC-BY-3.0, CC-BY-4.0,
CC-BY-SA-3.0, CC-BY-SA-4.0 (icons), FSFAP (build files). The whole LICENSES/ directory is installed with the package,
with TRADEMARKS.md.

## History (newest first)

- 1.0.0 r1 (2027-01-01, the maintainer: ship Zrythm renamed as Gjallar with upstream's rename options): moved from
  wip/zrythm to packages/g/gjallar; -Dprogram_name=Gjallar -Dcustom_logo_and_splash=true, the data paths, desktop
  file, metainfo, man page/completions, English UI strings and client names fixed for the rename, our own icons, the
  splash files removed; the launcher's ldconfig fix extended to the gdb/valgrind helpers; Carla is now the 2.6.0-alpha1
  snapshot. Not built.
- 1.0.0 r1 (2027-01-01, the user: music apps): written, in wip/ because it needs Carla >= 2.6.0 (unreleased). Not built.
