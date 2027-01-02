# wolf-shaper

Wolf Shaper (Patrick Desaulniers, wolf-plugins): a waveshaper whose transfer curve is drawn in a graph editor, for
distortion, saturation and clipping, with oversampling, a DC filter and a bipolar mode. Built with DPF (the DISTRHO
Plugin Framework) as LV2 (/usr/lib/lv2/wolf-shaper.lv2), VST2 (/usr/lib/vst/wolf-shaper-vst.so), VST3, CLAP, DSSI
(/usr/lib/dssi) and a standalone JACK program, /usr/bin/wolf-shaper. For the user's request (2027-01-01): every plugin
for the audio apps.

## Source

v1.0.2 (2023-05-14) is the newest release. Its release assets include `wolf-shaper-v1.0.2-source.tar.gz`, made by
upstream's tools/bundle-source.sh with the dpf submodule (and DPF's pugl) inside, which is used: one source, the
release as upstream made it. (The tag archive has dpf empty.)

## Licences

The plugin is GPL-3.0 (LICENSE; the plugin reports "GPL v3+", recorded as GPL-3.0-or-later). Bundled: DSPFilters
(Vinnie Falco) MIT, stated in its README and source headers (it has no licence file: the README is installed); the Chivo
fonts OFL-1.1. DPF and pugl ISC; from DPF: the VST2 headers BSD-3-Clause, nanovg Zlib, DejaVu Sans Bitstream-Vera,
RtAudio/RtMidi MIT. All licence files are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true CLANG=true SKIP_STRIPPING=true`, as packages/z/zam-plugins: NOOPT drops DPF's
  -mtune/-msse flags (our CFLAGS decide, plain -march=x86-64); CLANG skips its compiler probe. No Audio Unit target in
  this DPF (2023), so no BUILD_AU.
- LADSPA is off in upstream's src/Makefile (BUILD_LADSPA=false): a LADSPA plugin has no UI, and the curve is drawn
  in the UI, so it would be a fixed default curve. Left so; Audacity 3 loads the LV2, VST2 and VST3 versions.
- No cairo, no dbus: the Makefile builds only DPF's OpenGL libdgl and disables the file browser.
- ALSA, libpulse-simple and SDL2 are builddeps for the JACK program's native-audio fallback (used when no JACK server
  answers), as zam-plugins. generate-ttl.sh is bash: bash is a hostdep.
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages): the plugin's sources, DSPFilters, DPF's mains for each format and libdgl: no errors. Not built.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (packages/s/stomptuner's patch,
fitted to this DPF copy; applied in `setup`) adds, after `jackbridge_activate`, an optional connection to the first
physical ports found with `jack_get_ports(..., JackPortIsPhysical | ...)`, never by jackd's `system:playback_N` names
(cf. packages/g/geonkick/NOTES.md); it is compiled only with `FENRIROS_JACK_AUTOCONNECT` defined (bit 1: inputs from
the first capture ports, bit 2: outputs to the first playback ports). Built with 2: the output goes to the default
output device (PipeWire's libjack lists the default sink's ports first); the input stays unconnected, since a
microphone shaped and played to the speakers howls: connect a source in a patchbay (qpwgraph). Not tested on a
running system. Inside a host (Ardour, Carla) the host routes the plugin.

## UIs

X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland.

## Add-on

files/org.fenriros.plugins.WolfShaper.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 1.0.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
