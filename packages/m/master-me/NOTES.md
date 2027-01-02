# master-me

master_me (Klaus Scheuermann, with magnetophon, x42, jkbd; GUI and plugin by falkTX): automatic mastering for live
streams, podcasts and internet radio. A chain after the mix: noise gate, EQ, a leveler that rides the gain towards a
target loudness (LUFS, EBU R128 metering), knee compressor, multiband compressor, limiter and brickwall, with no
latency and easy presets. Written in Faust, built with DPF (the DISTRHO Plugin Framework) as LV2
(/usr/lib/lv2/master_me.lv2, plus the master_me-easy-presets.lv2 preset bundle), VST2, VST3, CLAP, LADSPA (DSP only)
and a standalone JACK program, /usr/bin/master_me. For the user's request (2027-01-01): every plugin for the audio
apps. The package is named master-me: dkbuild's package names have no `_` (SPEC.md); the files keep upstream's
master_me.

## Source

1.3.1 (2025-07-02) is the newest release. Its assets include `master_me-1.3.1-src.tar.xz`, made by upstream's `make
tarball` with the dpf and dpf-widgets submodules and the Faust-generated C++ (pregen/) inside, which is used: one
source, the release as upstream made it.

The DSP comes from master_me.dsp through faustpp (Faust); upstream ships that output in pregen/, and the build uses it
(the Makefile runs faustpp only for its `pregen` target). Regenerating it would need faust and faustpp, which are not
packaged (faust is in docs/audio-plugins.md's batch 30); the .dsp sources are in the tarball.

## Licences

GPL-3.0-or-later (LICENSE; the plugin's metadata says GPLv3+). Bundled: dpf-widgets ISC, Dear ImGui, imgui-knobs and
implot MIT, imgui-toggle ISC, nlohmann json (a header in plugin/widgets) MIT; DPF and pugl ISC; from DPF: the VST2
headers BSD-3-Clause, nanovg Zlib, DejaVu Sans Bitstream-Vera. The licence files are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true CLANG=true SKIP_STRIPPING=true`, as packages/z/zam-plugins: NOOPT drops DPF's
  -mtune/-msse flags (our CFLAGS decide, plain -march=x86-64); CLANG skips its compiler probe. plugin/Makefile lists an
  `au` target, which is empty off macOS, so no BUILD_AU is needed. Dear ImGui and implot include <immintrin.h> for
  SSE1 intrinsics on x86_64, which the x86-64 baseline has.
- plugin/Makefile exports SKIP_NATIVE_AUDIO_FALLBACK=true (upstream's choice): the JACK program has no ALSA/PulseAudio/
  SDL fallback, so it runs on JACK only, which PipeWire's libjack is. Hence no alsa/pulse/sdl builddeps.
- dbus: the UI's inspector window opens DPF's file browser (DGL_USE_FILE_BROWSER), which uses the desktop portal over
  D-Bus. build/Logo.hpp is made by dpf/utils/res2c.py: python is a hostdep; generate-ttl.sh is bash.
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages): the plugin, UI, Dear ImGui and implot sources, DPF's mains for each format and libdgl: no
  errors. Not built.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (packages/s/stomptuner's patch,
fitted to this DPF copy; applied in `setup`) adds, after `jackbridge_activate`, an optional connection to the first
physical ports found with `jack_get_ports(..., JackPortIsPhysical | ...)`, never by jackd's `system:playback_N` names
(cf. packages/g/geonkick/NOTES.md); compiled only with `FENRIROS_JACK_AUTOCONNECT` defined (bit 1: inputs from the
first capture ports, bit 2: outputs to the first playback ports). Built with 2: the output goes to the default output
device (PipeWire's libjack lists the default sink's ports first); the input stays unconnected, since a microphone
processed and played to the speakers howls: connect the source to master it (a player, OBS) in a patchbay (qpwgraph).
Not tested on a running system. Inside a host (Ardour, Carla, OBS through a host) the host routes the plugin.

## UIs

X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland. The LADSPA version has no UI.

## Add-on

files/org.fenriros.plugins.MasterMe.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm, with keywords for mastering, loudness
(LUFS, EBU R128, normalization), limiter, compressor, streaming and podcasts.

## History (newest first)

- 1.3.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
