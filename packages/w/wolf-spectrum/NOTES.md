# wolf-spectrum

Wolf Spectrum (Patrick Desaulniers, wolf-plugins): a scrolling spectrogram of the audio passing through (log or linear
frequency scale, resizable), built with DPF (the DISTRHO Plugin Framework) as LV2 (/usr/lib/lv2/wolf-spectrum.lv2),
VST2 (/usr/lib/vst/wolf-spectrum-vst.so) and a standalone JACK program, /usr/bin/wolf-spectrum. The audio passes
through unchanged. Useful to see a voice's harmonics while singing. For the user's request (2027-01-01): every plugin
for the audio apps.

## Source

v1.0.0 (2019-04-15) is the newest release and tag (the default branch has later commits, no later tag). Its release
assets include `wolf-spectrum-v1.0.0-source.tar.gz` with the dpf submodule inside (a 2019 DPF, with its own pugl
copy), which is used: one source, the release as upstream made it.

## Licences

The plugin is GPL-3.0 (LICENSE; the plugin reports "GPL v3+", recorded as GPL-3.0-or-later). Bundled in Libs/: kissfft
BSD-3-Clause, inih BSD-3-Clause, varchunk Artistic-2.0; the Chivo fonts OFL-1.1. This DPF: ISC, its VeSTige VST2
header GPL-2.0-or-later (in the header, no separate file), nanovg Zlib, DejaVu Sans Bitstream-Vera. The licence files
are installed.

## Build choices

- `make PREFIX=/usr NOOPT=true SKIP_STRIPPING=true`: this 2019 DPF has no CLANG switch (it does not probe the
  compiler); NOOPT=true drops its -mtune=generic -msse -msse2 -mfpmath=sse (our CFLAGS decide, plain -march=x86-64);
  SKIP_STRIPPING leaves stripping to the packager.
- Two seds in DPF for clang (each explained in `setup`, each checked): dpf/dgl/Makefile compiles with -fpermissive,
  which lets GCC accept two invalid C++ conversions (an int initialising the PuglEvent union's enum member in
  pugl_x11.c, a `const uchar*` passed as `unsigned char*` in NanoVG.cpp); clang ignores -fpermissive and stops on
  both (seen with `clang++ -fsyntax-only` on the host). The fixes are what later DPF/pugl versions write.
- The JACK program links libjack directly (pkg-config `jack`): PipeWire's, from pipewire-devel. No DSSI/LADSPA
  (upstream builds neither), so no liblo.
- generate-ttl.sh is bash: bash is a hostdep.
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages): the plugin's sources, DPF's LV2, JACK and VST mains, libdgl (with the two seds) and the TTL
  generator: no errors. Not built.

## Default audio

DPF's standalone JACK program connects no ports. files/dpf-jack-autoconnect.patch (packages/s/stomptuner's patch,
written for this older DPF, which calls libjack directly: `jack_get_ports`/`jack_connect` instead of jackbridge;
applied in `setup`) adds, after `jack_activate`, an optional connection to the first physical ports found with
`JackPortIsPhysical`, never by jackd's `system:capture_N` names (cf. packages/g/geonkick/NOTES.md); compiled only with
`FENRIROS_JACK_AUTOCONNECT` defined (bit 1: inputs from the first capture ports, bit 2: outputs to the first playback
ports). Built with 1, as the tuner: the spectrogram shows the system's default input (PipeWire's libjack lists the
default source's ports first); its outputs, the input passed through, stay unconnected, so a microphone is not played
to the speakers. Not tested on a running system. Inside a host (Ardour, Carla) the host routes the plugin.

## UIs

X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland.

## Add-on

files/org.fenriros.plugins.WolfSpectrum.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm (LV2 in all of them).

## History (newest first)

- 1.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
