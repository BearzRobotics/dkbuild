# carla

Carla (falkTX, KXStudio): an audio plugin host. Loads LV2, VST2, VST3, CLAP, LADSPA, DSSI plugins, SF2/SF3 (through
FluidSynth) and SFZ (its own sfzero), JSFX (ysfx), plus its internal plugins; runs them as a rack, a patchbay, or one
JACK client per plugin. The frontend is Python + PyQt5; the engine is C++ (libcarla_standalone2 and friends in
/usr/lib/carla). Also installed as an LV2 and a VST2 plugin itself (carla.lv2, carla.vst: Carla inside Ardour or
another host), and carla-control (remote control over OSC).

Release 2.5.10 (2025-07-31, GitHub tag v2.5.10, the latest stable; master has the unreleased 2.6 work, which drops
JUCE). The frontend in this release is PyQt5 only (pyuic5 and pyrcc5 at build time, found with `which`; PyQt6 is not
supported by 2.5.x), so python-pyqt5 is a host and run dependency. qt5-qtbase-devel is for the "theme" (a Qt5 style
plugin, /usr/lib/carla/styles) and the Qt5 LV2 UI bridge. The GTK2/GTK3 LV2 UI bridges are always built and load GTK
at run time.

## Recipe notes

- Build: upstream's Makefile (no configure). `make features` in setup prints what was found. Builddeps follow
  source/Makefile.deps.mk's pkg-config checks: alsa, libpulse-simple, sdl2 (sdl2-compat), liblo, fluidsynth, sndfile,
  libmagic (file), x11 + xcursor + xext + freetype2 (JUCE for VST3 hosting), gl + fontconfig (DGL and the ysfx UI).
  install checks that the frontend, the theme, carla-control and the LV2 plugin were made, so a missing tool fails
  the build instead of leaving a headless Carla.
- Not used: ffmpeg (Makefile.deps.mk takes only libavcodec <= 56.60.100, FFmpeg 2.x; ours is newer, so audio files
  are read by its bundled dr_libs and libsndfile instead: an upstream limit, not a choice here). libinstpatch
  (HAVE_FLUIDSYNTH_INSTPATCH, DLS files through FluidSynth): not in the tree, and our fluidsynth is built without
  it too; packaging libinstpatch and rebuilding fluidsynth would add DLS to both (left for the maintainer).
- musl: ysfx uses fts(3) (musl-fts, -lfts, as Alpine and Chimera); water and juce_core use glibc's struct stat64
  (sed to stat, as Alpine's stats64_2_stats.patch); source/Makefile.mk adds the GCC-only -fno-gnu-unique, which
  clang rejects (commented out by a sed).
- x86-64 baseline: upstream adds -mtune=generic -msse -msse2 -mfpmath=sse on x86, all within plain x86-64; -O3 and
  -ffast-math are upstream's choice, our CFLAGS follow them.
- Runtime: python-rdflib (LADSPA RDF information), python-pyliblo3 (written with this recipe; carla-control needs
  it), `which` (the /usr/bin/carla scripts find python3 with it).

## Audio: JACK through PipeWire (2027-01-01)

Carla is JACK-first. Its default driver (source/frontend/carla_shared.py) is JACK when /usr/bin/jackd, jackdbus or
**pw-jack** exists, else PulseAudio. FenrirOS's pipewire package installs /usr/bin/pw-jack, and pipewire-libs
installs libjack.so.0 in /usr/lib (PipeWire's JACK, meson -Dpipewire-jack=enabled -Dlibjack-path=/usr/lib); Carla's
jackbridge opens libjack.so.0 with dlopen. So Carla starts on JACK, served by PipeWire, with no jackd (carla lists
pipewire and pipewire-libs as rundeps because dlopen leaves no soname dependency for apk to see).

Default in/out: with JACK, Carla's default process mode is one JACK client per plugin, and it connects nothing
itself unless the engine's device is "Auto-Connect ON" (rack and patchbay modes connect system:capture_1/2 and
system:playback_1/2). The connections are made in Carla's patchbay, qpwgraph, or by WirePlumber's policy for JACK
nodes. No default was changed: the clean alternative (CARLA_DEFAULT_AUDIO_DRIVER = "PulseAudio", which follows the
desktop's default device through pipewire-pulse) would give up JACK transport and per-plugin clients, which is why
people use Carla with a DAW; left for the maintainer. Not verified on a running system: which ports PipeWire's JACK
names system:playback_N, and whether WirePlumber links Carla's JACK ports to the default device by itself.

## Desktop entries

As upstream: carla.desktop Name=Carla, GenericName=Carla Plugin Host, Comment=Audio Plugin Host, no Keywords;
carla-control.desktop Name=Carla Control, Comment=Audio Plugin Host (OSC Control), no Keywords; the rack,
patchbay and JACK single/multi entries are NoDisplay. Added for the software centre: carla.desktop
Keywords=plugins;host;lv2;vst;rack; and carla-control.desktop Keywords=plugins;host;osc;remote;. The AppStream file
(studio.kx.carla.appdata.xml) is moved from share/appdata to share/metainfo.

## Snapshot (opted in)

Since 2027-01-01 a git commit of Carla's main branch, not a release, opted in by the maintainer ("opt Carla into a
snapshot so Zrythm builds"): Zrythm 1.0.0 requires carla-host-plugin >= 2.6.0 and calls carla_plugin_discovery_start,
which only the main branch ("2.6.0-alpha1") has; the last release is 2.5.10. Commit 948991d7 (2024-04-21) is the one
Nixpkgs builds Zrythm 1.0.0 against (pkgs/by-name/zr/zrythm, "carla-unstable"); main has moved on (97a9e074,
2026-03-19, 94 commits later) but that is untested with Zrythm. Go back to a release when 2.6.0 is out. The commit
has no bundled JUCE and guards water's stat64 with __GLIBC__, so neither stat64 edit is needed; the frontend is still PyQt5. LMMS's
carla-export patch still applies (CARLA_API_EXPORT).

## History (newest first)

- 2.6.0_alpha1_git20240421 r1 (2027-01-01, the maintainer: snapshot for Zrythm, opted in): 2.5.10 -> commit
  948991d7. Not built.
- 2.5.10 r1 (2027-01-01, the user: Carla and qpwgraph): written. Not built.
