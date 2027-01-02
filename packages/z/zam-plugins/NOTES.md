# zam-plugins

Damien Zammit's plugins, built with DPF (DISTRHO Plugin Framework): ZamComp, ZamCompX2 (compressors),
ZaMultiComp, ZaMultiCompX2 (multiband compressors), ZamTube (tube amp), ZamEQ2 (2-band parametric EQ), ZamGEQ31
(31-band graphic EQ), ZamAutoSat (saturation), ZamGate, ZamGateX2, ZamHeadX2 (HRTF stereo widener), ZaMaximX2
(maximiser/limiter), ZamDelay, ZamDynamicEQ, ZamPhono (RIAA), ZamVerb (convolution reverb), ZamGrains (granular),
ZamNoise (noise reduction), ZamEcho (4.5's new one). Each as LV2 (/usr/lib/lv2), VST2 (/usr/lib/vst), VST3
(/usr/lib/vst3), CLAP (/usr/lib/clap), LADSPA for 14 of them (/usr/lib/ladspa, DSP only), and a standalone JACK
program in /usr/bin (ZamComp, ZamEQ2, ...). The tree also has ZamChild670, ZamPiano, ZamSFZ and ZamSynth, which
upstream's top Makefile does not build (not in its PLUGINS list); left so.

## Sources

Release 4.5 (2026-04-04). Its GitHub release has binaries only, no source tarball with the submodules, so: the tag
archive, plus the submodule `dpf` (github.com/DISTRHO/DPF) at the commit 4.5 records, 461ea6d4 (2026-02-28), and
DPF's own submodule `dgl/src/pugl-upstream` (github.com/DISTRHO/pugl) at the commit that DPF commit records,
47b8f6d6. DPF and DISTRHO's pugl fork have no releases; pinning the commits the release records is the release as
upstream made it, not a snapshot choice of ours. (Checked with `gh api` on the trees, 2027-01-01.)

ZamHeadX2 and ZamVerb use the copy of Fons Adriaensen's zita-convolver 4.0.0 in lib/ (HAVE_ZITA_CONVOLVER is not
set; there is no zita-convolver package in the tree). A zita-convolver package would let them link the system's.

## Licences

Plugins GPL-2.0-or-later (COPYING, sources "version 2 or later"); lib/zita-convolver GPL-3.0-or-later; DPF and pugl
ISC; from DPF: the VST2 headers (Xaymar's vst2sdk) BSD-3-Clause, CLAP headers and RtAudio/RtMidi (JACK programs'
fallback) MIT, nanovg Zlib, the DejaVu Sans font built into libdgl (dgl/src/Resources.cpp) Bitstream-Vera; the LADSPA
header DPF carries is LGPL-2.1-or-later (an API header; DPF's LICENSING.md). All licence files are installed.

## Build choices

- CPU flags: DPF's Makefile.base.mk adds `-O3 -mtune=generic -msse -msse2 -mfpmath=sse` on x86 (all in the x86-64
  baseline, no AVX anywhere). NOOPT=true, DPF's own switch, replaces them with `-O2 -ffast-math`; our CFLAGS and
  CXXFLAGS come after DPF's flags on every compile line. No upstream source is changed.
- CLANG=true: DPF detects the compiler by piping an `echo -e` string through `$(CC) -E` in `$(shell)`; given
  explicitly, the probe is skipped (and no GCC-only -fno-gnu-unique is added).
- dpf/utils/generate-ttl.sh (the LV2 .ttl generator, run at build time) is a bash script: bash is a hostdep.
- Builddeps for DPF's optional parts, all built: cairo (libdgl-cairo, built by `make -C dpf/dgl`), dbus (file browser),
  liblo (DSSI/OSC), Xcursor/Xext/Xrandr (pugl), and ALSA, libpulse-simple and SDL2 for the JACK programs' fallback
  when no JACK server answers.
- Default audio devices (2027-01-01, the user): the standalone programs load libjack (PipeWire's) with dlopen and make
  no connections themselves (DPF's DistrhoPluginJACK.cpp has no auto-connect); connect them in a patchbay (qpwgraph).
  Inside a host (Ardour, Carla) the host routes them. Changing that would mean patching DPF; not done.
- UIs: the LV2/VST/CLAP UIs are X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland. The DSP needs no
  display; LADSPA versions have no UI at all.
- An AppStream add-on (files/org.fenriros.lv2.zam.metainfo.xml) extends `ardour9` (Ardour 9's desktop file) and
  `org.audacityteam.Audacity`.

## History (newest first)

- 4.5 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
