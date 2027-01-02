# iem-plugin-suite

The IEM Plug-in Suite (Institute of Electronic Music and Acoustics, Graz): 21 Ambisonic plugins up to 7th order
(64 channels), made with JUCE and CMake. AllRADecoder, BinauralDecoder, CoordinateConverter, DirectionalCompressor,
DirectivityShaper, DistanceCompensator, DualDelay, EnergyVisualizer, FdnReverb, GranularEncoder, MatrixMultiplier,
MultiBandCompressor, MultiEncoder, MultiEQ, OmniCompressor, ProbeDecoder, RoomEncoder, SceneRotator, SimpleDecoder,
StereoEncoder, ToolBox. Built here: LV2 (/usr/lib/lv2/<Name>.lv2, URIs http://plugins.iem.at/<Name>), VST3
(/usr/lib/vst3/IEM/<Name>.vst3, upstream's system-wide layout) and the standalones (/usr/bin/iem-<Name>).

## Source

Tag v1.16.0 (2026-09-30), the latest release, from git.iem.at (upstream's home; the GitLab tag archive).
Submodules at the commits the tag records: JUCE be29c814 = JUCE's tag 9.0.3 (the tag archive), and
resources/ht-api-juce f1f7b2a0 (fholzm's copy of Supperware's head tracker API, MIT; SceneRotator reads the
Supperware head tracker over MIDI with it).

## Build choices

- **Formats**: upstream builds only the standalones by default; LV2, VST3 and the standalones are built here.
  VST2 (needs Steinberg's VST2 SDK) and AAX (Avid's signing) are left out: not free software.
- IEM_POST_BUILD_INSTALL=NO: the default (USER) copies every plugin into the build user's ~/.lv2 and ~/.vst3.
- **LV2 limit (upstream's README)**: LV2 cannot tell a plugin the channel count, so the automatic order selection
  does not work in LV2 and the order has to be set by hand in each plugin; upstream recommends VST3 in DAWs.
- BinauralDecoder uses FFTW (fftw3f) for its convolution, as upstream's Linux build (JUCE_DSP_USE_STATIC_FFTW:
  JUCE's FFT calls fftwf_ directly; here it links the shared libfftw3f).
- JUCE 9.0.3 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__): no JUCE edits. JUCE 9 includes <X11/extensions/XInput2.h> and opens libXi.so.6: libxi-devel and libxi.
- CPU: no -march or SIMD flags upstream (grep of the CMake files and sources outside JUCE: nothing beyond SSE2).
- No source edits.
- No test suite upstream: `!check`. `jobs:8`: 21 JUCE plugins in three formats each.
- **Standalone names**: upstream's files are the bare plugin names (BinauralDecoder, ToolBox, ...), too generic for
  /usr/bin: installed as iem-<Name>. No desktop entries: upstream ships none, and 21 menu entries for tools that
  are used inside a DAW would crowd the menu. A maintainer decision if they are wanted.

## Default audio (standalones)

IEM's own standalone window (resources/Standalone, JUCE_USE_CUSTOM_PLUGIN_STANDALONE_APP). JUCE_JACK is not set, so
JUCE creates only its ALSA type, and IEM appends its own JACK type ("JACK(iem)", libjack opened with dlopen). With
no saved settings the device manager starts on the first type, ALSA, whose "default" device JUCE lists first:
PipeWire's default sink and source. IEM's JACK type registers its ports without connecting them (jack_connect is
declared but never called; the user connects in qpwgraph or Carla), so it does not depend on jackd's
system:playback_N names. Audio input starts muted ("shouldMuteInput" true, against feedback), as JUCE's standalone.
Nothing changed. Not tested on a running system.

## AppStream add-on (files/org.fenriros.plugins.IEMPluginSuite.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla), `org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar),
`element` and `com.giadamusic.Giada`. Not Audacity 4 or 3: their tracks are mono or stereo, and Ambisonic plugins
need 4 to 64 channels.

## Licences

- The suite: GPL-3.0-or-later (LICENSE, source headers). resources/NewtonApple (convex hull): GPL-3.0 by its header.
  resources/WalshHadamard: MIT. Roboto fonts (compiled in): Apache-2.0 (no licence file in the tree).
- ht-api-juce: MIT (installed as ht-api-juce-LICENSE).
- JUCE 9: AGPL-3.0-only (the open-source option), so the plugins as distributed are under AGPL-3.0 as well; the
  VST3 SDK (MIT), JUCE's bundled zlib, libpng, libjpeg and the rest as in JUCE-LICENSE.md.

## Not checked

Nothing was built or compiled: the plugin sources need JUCE's generated JuceHeader.h and the juce_opengl headers
(libglvnd), which the host does not have. musl: grep of the sources outside JUCE for execinfo, __GLIBC__, stat64,
_NL_: nothing. libc++: not checked.

## History (newest first)

- 1.16.0 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
