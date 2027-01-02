# liquidsfz

liquidsfz (Stefan Westerfeld, the SpectMorph author): a sampler library that loads and plays SFZ instruments and
Hydrogen drum kits. Built here: the library (`libliquidsfz.so` and `libliquidsfz.a`, header `liquidsfz.hh`,
`liquidsfz.pc`), the LV2 instrument with its X11/OpenGL GUI (Dear ImGui on pugl, both bundled in 3rdparty/ and
linked in statically; /usr/lib/lv2/liquidsfz.lv2) and the `liquidsfz` command-line player (JACK, readline prompt).

## Source

Release 0.4.2 (2026-10-20), the latest; the release's own tar.bz2 from GitHub (configure already generated).

## Decisions

- **Shared and static library**: configure.ac has `AC_DISABLE_SHARED` (upstream ships static builds); the recipe
  turns both on. With the static library enabled, upstream's plugin rule links `lib/.libs/libliquidsfz.a` (built
  with `LT_INIT([pic-only])`), so the plugin does not need `libliquidsfz.so` at run time.
- **libc++**: lib/argparser.cc calls atoi/atof without `<cstdlib>` (libstdc++ brings it in through `<string>`;
  libc++ does not). A sed adds the include. Checked with `clang++ -std=c++17 -march=x86-64 -fsyntax-only` on every
  lib/, src/ and lv2/ source against the repository's libsndfile, PipeWire (jack), lv2, X11 and GL headers: that was
  the only error. musl: no glibc-only calls found (the file dialog uses posix_spawn and /proc).
- **CPU flags**: upstream adds only `-ftree-vectorize`; no -march or SIMD flags.
- **FFTW**: `--with-fftw` is "testing" in configure.ac (a test tool only) and off by default; not used.
- **File dialog**: the plugin GUI's "Load" button runs /usr/bin/kdialog (first under KDE), zenity or yad. zenity is a
  rundep so the button works on every desktop.

## Default audio

The `liquidsfz` program is a JACK client; under PipeWire it runs on pipewire-libs' libjack.so.0 without jackd.
Upstream registers `audio_out_1/2` and `midi_in` and connects nothing, so it is silent until the user wires it.
patches/jack-default-output.patch connects the two outputs after `jack_activate` to the first two physical playback
ports (`jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsInput)`, the first one twice on
a mono device), as sfizz_jack and geonkick do here. PipeWire's libjack lists the default sink's ports first
(cf. guitarix/NOTES.md), so it plays to the desktop's default output; under jackd these are system:playback_1/2. The
setup step checks the patch is in. The MIDI input is not connected (the user connects a keyboard in qpwgraph or
Carla). Not tested on a running system.

The plugin's audio is routed by its host.

## Licences

MPL-2.0 (liquidsfz), MIT (bundled pugixml in lib/, Dear ImGui in 3rdparty/imgui), ISC (pugl in 3rdparty/pugl),
Bitstream-Vera (the DejaVu LGC Sans font installed in the plugin bundle). Only LICENSE (MPL-2.0) is in the tarball;
the others' notices are in their source headers.

## History (newest first)

- 0.4.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
