# spectacle-analyzer

Spectacle (Jean Pierre Cimalando): a real-time spectral analyser (short-time Fourier transform, with multi-rate
variants for a finer low end) that draws the spectrum of the audio passing through on a logarithmic musical scale,
with zoom, peak and cursor readouts, adjustable resolution, step, attack and release. Built with DPF (the DISTRHO
Plugin Framework) as LV2 (/usr/lib/lv2/spectacle-analyzer.lv2), VST2 (/usr/lib/vst/spectacle-analyzer-vst.so) and a
standalone JACK program, /usr/bin/spectacle-analyzer. The audio passes through unchanged. For the user's request
(2027-01-01): every plugin for the audio apps.

The package is named spectacle-analyzer, upstream's own name for the release tarball, the bundle and the program (2.0
"renamed the standalone to avoid a conflict with existing programs"): packages/s/spectacle is KDE's screenshot tool.

## Source

v2.0 (2021-05-12) is the newest release and tag. Its release assets include `spectacle-analyzer-v2.0.tar.gz` with
the dpf submodule (a 2020 DPF, its own pugl copy) inside, which is used: one source, the release as upstream made it.

## Licences

ISC (LICENSE). Bundled in thirdparty/: blink (WebKit's DenormalDisabler) BSD-2-Clause, hiir WTFPL, rt_semaphore
BSD-2-Clause, simpleini MIT, spin_mutex MIT or BSD-2-Clause, spline BSD-3-Clause, stb_truetype MIT; the Liberation Sans
and Font Awesome 5 fonts compiled in, OFL-1.1. This DPF: ISC, its VeSTige VST2 header GPL-2.0-or-later (in the
header), nanovg Zlib, DejaVu Sans Bitstream-Vera. The licence files are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true SKIP_STRIPPING=true`: NOOPT=true drops this DPF's -mtune=generic -msse -msse2 (our
  CFLAGS decide, plain -march=x86-64); this 2020 DPF has no CLANG switch and probes nothing. hiir (the bundled
  oversampler) has SSE/AVX classes, but Spectacle includes only its FPU ones.
- Two seds for libc++ (each explained and checked in `setup`): format_string.cpp needs <cstdlib> for free(), the
  bundled spline.cpp <algorithm> for std::lower_bound; libstdc++ brings both in through other headers. Found with
  `clang++ -fsyntax-only` on the host.
- The fonts are turned into C arrays at build time with zcat, od and awk: gzip and gawk are hostdeps; generate-ttl.sh
  is bash. FFTW's single-precision library (fftw3f, in fftw-devel) does the transforms.
- The JACK program links libjack directly (pkg-config `jack`): PipeWire's, from pipewire-devel. Upstream builds no
  DSSI or LADSPA.
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages): every source in the Makefile's lists (with the seds), DPF's LV2, JACK and VST mains, libdgl and the
  TTL generator: no errors. Not built.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (packages/s/stomptuner's patch,
written for this older DPF, which calls libjack directly: `jack_get_ports`/`jack_connect` instead of jackbridge;
applied in `setup`) adds, after `jack_activate`, an optional connection to the first physical ports found with
`JackPortIsPhysical`, never by jackd's `system:capture_N` names (cf. packages/g/geonkick/NOTES.md); compiled only with
`FENRIROS_JACK_AUTOCONNECT` defined (bit 1: inputs from the first capture ports, bit 2: outputs to the first playback
ports). Built with 1, as the tuner: the analyser shows the system's default input (PipeWire's libjack lists the default
source's ports first); its outputs, the input passed through, stay unconnected, so a microphone is not played to the
speakers. Not tested on a running system. Inside a host (Ardour, Carla) the host routes the plugin.

## UIs

X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland. The analysis runs only while the UI is open.

## Add-on

files/org.fenriros.plugins.Spectacle.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm (LV2 in all of them).

## History (newest first)

- 2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
