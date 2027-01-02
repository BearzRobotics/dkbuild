# dragonfly-reverb

Michael Willis's reverb plugins, built with DPF: Dragonfly Hall Reverb, Room Reverb, Plate Reverb and Early
Reflections. LV2 (/usr/lib/lv2), VST2 (/usr/lib/vst), VST3 (/usr/lib/vst3), CLAP (/usr/lib/clap) and a standalone
JACK program for each in /usr/bin (DragonflyHallReverb, ...). No LADSPA (upstream's TARGETS).

Release 3.2.10 (2023-04-23) is still the latest release; the repository has had commits since, not released. The
release's own `-src.tar.xz` asset has the DPF and pugl submodules in it, so it is the only source.

## Licences

Dragonfly's own code GPL-3.0-or-later (LICENSE, sources "version 3, or any later version"); the bundled subset of
freeverb3 (common/freeverb, Teru Kamogashira) GPL-2.0-or-later; kiss_fft BSD-3-Clause; Bitstream Vera Sans (the UI's
font, compiled in: common/Bitstream_Vera_Sans_Regular.cpp; DPF's libdgl also has DejaVu Sans) Bitstream-Vera; DPF and
pugl ISC; DPF's VST2 headers (Xaymar's vst2sdk) BSD-3-Clause, CLAP headers MIT, nanovg Zlib. Licence files installed.

## Build choices

- CPU flags: as zam-plugins, DPF's `-O3 -mtune=generic -msse -msse2 -mfpmath=sse` (x86-64 baseline, no AVX) are
  replaced by DPF's own NOOPT=true (`-O2 -ffast-math`); our CFLAGS/CXXFLAGS follow DPF's on every compile line.
  CLANG=true skips DPF's compiler probe. No upstream source is changed.
- freeverb3 is the bundled copy (upstream's default; SYSTEM_FREEVERB3=true would want a freeverb3 package, which the
  tree does not have; freeverb3's own last release is old and unmaintained). Its headers use dynamic exception
  specifications (`throw(std::bad_alloc)`), which C++17 removed: DPF compiles C++ with -std=gnu++11, where they are
  allowed; a -std in our CXXFLAGS would break that.
- upstream's plugin Makefiles set SKIP_RTAUDIO_FALLBACK and FILE_BROWSER_DISABLED: the standalone programs need JACK
  (PipeWire's libjack, loaded with dlopen) and the UIs have no file dialog (none is needed). Kept.
- `make install` does not exist; the install step copies bin/ as Arch and Debian do.
- dpf/utils/generate-ttl.sh (LV2 .ttl generation at build time) is bash: hostdep.
- Default audio devices (2027-01-01, the user): the standalone programs make no connections (DPF's JACK wrapper has no
  auto-connect); connect them with a patchbay (qpwgraph), or use the plugins inside a host.
- UIs: X11 OpenGL windows (pugl); on Wayland they need XWayland. The DSP needs no display.
- An AppStream add-on (files/org.fenriros.lv2.dragonfly.metainfo.xml) extends `ardour9` (Ardour 9's desktop file) and
  `org.audacityteam.Audacity`.

## History (newest first)

- 3.2.10 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
