# ninjas2

Ninjas 2 (Clearly Broken Software: Rob van den Berg, Patrick Desaulniers and others): a sample slicer. It loads a
sample or loop (WAV, FLAC, OGG, MP3, through libsndfile and the bundled minimp3), slices it by hand, evenly or at
detected onsets (aubio), and maps the slices to MIDI notes, each with its own play mode, pitch bend and ADSR; an
on-screen keyboard plays them too. Built with DPF (the DISTRHO Plugin Framework) as LV2
(/usr/lib/lv2/ninjas2.lv2), VST2 (/usr/lib/vst/ninjas2-vst.so) and a standalone JACK program, /usr/bin/ninjas2. An
instrument (no audio inputs). For the user's request (2027-01-01): every plugin for the audio apps.

## Source

v0.2.0 (2020-01-17) is the newest and last release: the repository is archived (read-only) since 2023. Its release
assets include `ninjas2-v0.2.0-source.zip` with the dpf submodule (a 2019 DPF) inside, which is used: one source, the
release as upstream made it. The archive also has deps/ (flac, libogg, libvorbis, libsndfile, libsamplerate sources for
upstream's static Windows/macOS builds) and aubio/ (aubio 0.4.6 for a static build): the Linux build here uses neither
(system libsndfile, libsamplerate and, with USE_SYSTEM_AUBIO=true, aubio).

## Licences

GPL-3.0-or-later (LICENSE and the source headers). Bundled: minimp3 CC0-1.0 (public-domain dedication in the header),
Font Awesome 4's font (Resources/fontawesome-webfont.ttf, compiled in) OFL-1.1. This DPF: ISC, its VeSTige VST2 header
GPL-2.0-or-later (in the header), nanovg Zlib, DejaVu Sans Bitstream-Vera. The licence files are installed.

## Build choices

- `make USE_SYSTEM_AUBIO=true NOOPT=true SKIP_STRIPPING=true`: the system's aubio 0.4.9 instead of the 0.4.6 copy;
  NOOPT=true drops this DPF's -mtune=generic -msse -msse2 (our CFLAGS decide, plain -march=x86-64); this 2019 DPF has no
  CLANG switch and probes nothing.
- The Makefile has no install target: `install` copies bin/'s LV2 bundle, VST2 plugin and JACK program.
- Upstream builds no DSSI or LADSPA (an instrument with a sample browser; BUILD_DSSI=false, BUILD_LADSPA=false), so
  no liblo; no cairo (the OpenGL UI). The JACK program links libjack directly (pkg-config `jack`): PipeWire's, from
  pipewire-devel. generate-ttl.sh is bash: bash is a hostdep.
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages, aubio-devel's included): every source in the Makefile's lists, DPF's LV2, JACK and VST mains,
  libdgl and the TTL generator: no errors. Not built.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (packages/s/stomptuner's patch,
written for this older DPF, which calls libjack directly: `jack_get_ports`/`jack_connect` instead of jackbridge;
applied in `setup`) adds, after `jack_activate`, an optional connection to the first physical ports found with
`JackPortIsPhysical`, never by jackd's `system:playback_N` names (cf. packages/g/geonkick/NOTES.md); compiled only
with `FENRIROS_JACK_AUTOCONNECT` defined (bit 1: inputs, bit 2: outputs). Built with 2: the stereo output goes to the
default output device (PipeWire's libjack lists the default sink's ports first), so the on-screen keyboard is heard at
once. MIDI input (a keyboard) is still connected in a patchbay (qpwgraph). Not tested on a running system. Inside a
host (Ardour, Carla) the host routes the plugin.

## UIs

X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland. The sample browser is DPF's built-in X11 one.

## Add-on

files/org.fenriros.plugins.Ninjas2.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms and
org.zrythm.Zrythm; not Audacity, which hosts effects, not instruments.

## History (newest first)

- 0.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
