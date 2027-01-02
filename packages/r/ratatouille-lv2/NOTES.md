# ratatouille-lv2

Ratatouille: Hermann Meyer's (brummer10, Guitarix) neural amp simulator. It loads two models, Neural Amp Modeler
(.nam) files and RTNeural (.json / .aidax) files, and blends them, then runs the sound through two impulse-response
loaders (cabinets), with a phase-corrected delay, input/output gain and a noise gate. Built here: the LV2 plugin
(/usr/lib/lv2/Ratatouille.lv2, with its X11/Cairo UI drawn with libxputty, and the MOD UI upstream's default target
puts in the bundle), CLAP (/usr/lib/clap/Ratatouille.clap), VST2 (/usr/lib/vst/Ratatouillevst.so, through the
reverse-engineered VeSTige header, no Steinberg SDK) and the standalone program /usr/bin/Ratatouille with a desktop
entry. No models or IRs are shipped upstream; guitarml-tonelibrary has free RTNeural-format models for Proteus only
(a different JSON layout); NAM captures on ToneHunt have no redistribution grant (docs/audio-plugins.md).

## Source

v0.9.12 (2026-11-15) is the newest release. Its asset Ratatouille.lv2-v0.9.12-src.tar.xz (7.8 MB) is the tag with all
submodules in place: libxputty, NeuralAmpModelerCore (with its Eigen 5.0.1 and nlohmann/json 3.12.0), RTNeural (with
its Eigen 3.4.90 and json 3.11.1) and FFTConvolver. NeuralAmpModelerCore and RTNeural are compiled into the plugin as
static libraries (not packaged on their own: each project pins its own commit).

## Build choices

- **System Eigen and nlohmann/json**: the four bundled directories become links to /usr/include/eigen3 and
  /usr/include/nlohmann (the makefile puts them on the include path; RTNeural includes "../modules/json/json.hpp").
  NeuralAmpModelerCore's copies are the same versions as the system's (Eigen 5.0.1, json 3.12.0); RTNeural's Eigen
  is 3.4.90 (a pre-5.0 development snapshot), so RTNeural runs on Eigen 5.0.1 here, as NeuralAudio (neuralrack,
  neural-amp-modeler-lv2) does upstream.
- **CPU flags**: libxputty/Build/Makefile.base reads /proc/cpuinfo and adds -msse3 -mfpmath=sse -mfxsr and
  -march=x86-64-v3 (or -v2) to SSE_CFLAGS: the build machine's CPU. `make SSE_CFLAGS=` on the command line overrides
  it (make ignores the makefile's own assignments and `+=` to a command-line variable). FFTConvolver's SSE path
  (-DFFTCONVOLVER_USE_SSE=1) needs SSE only, which x86-64 has. Plain -march=x86-64 from our CFLAGS.
- **libc++**: FFTConvolver/Utilities.h includes <xmmintrin.h> inside its namespace; the same sed as impulseloader
  includes it at file scope first.
- **musl**: the standalone's PortAudio code assigns to `stderr` to hide PortAudio's probe messages; musl's stderr is
  `FILE *const`. The two assignments are kept for glibc only (the messages are printed here).
- `AR=llvm-ar`: the objects are LTO bitcode (-flto=auto, which clang accepts), put in static archives with `$(AR)`.
- `STRIP=true`: the packager strips. The makefile's CFLAGS for the C UI file is a `:=` of its own (our CFLAGS are not
  used for that one file; it gets -O2 and no CPU flags).
- Install paths are given (the makefile picks /usr/lib/... only when `whoami` is root); the desktop file and the SVG
  icon are installed by the recipe (upstream does that only as root, then runs update-desktop-database). The desktop
  file gets Keywords=guitar;amp;amplifier;neural;NAM;cabinet;impulse response; for the software centre.

Checked on 2027-01-01/02 on this machine (clang, libc++, musl) with headers extracted from the repository's packages
(eigen-devel 5.0.1, nlohmann-json-devel, lv2, cairo, X11, pipewire's JACK, portaudio): the NAM, RTNeural and engine
sources, the LV2 plugin and FFTConvolver compile (-fsyntax-only) after the setup step; FFTConvolver/Utilities.cpp fails
before the sed; the standalone (with the patch, JACK and PortAudio) and the C UI compile up to libxputty's generated
resource headers, which only the build makes. CLAP and VST2 were not checked past those headers.

## Default audio (standalone)

With PortAudio (built in here), the standalone first asks PortAudio for a device named "system" (jackd's, through
PortAudio's JACK host API), then "default" (ALSA), then "pulse". Under PipeWire there is no "system" device, so it
opens ALSA's "default" PCM, i.e. PipeWire's default source and sink, for input and output (48 kHz, 256 frames).
Upstream then switches its engine on and copies the input into the chain, so the default capture (a laptop
microphone) would be played through the amp to the speakers at once.

**Input off at start** (the outputs-only rule from the x42 decision; 2027-01-02, the maintainer):
patches/ratatouille-input-off.patch uses upstream's own power switch (the on/off switch at the top of the window,
LV2 port 14, engine.bypass, where 0 means off). After the engine is set up and the saved settings are read (which
also restores the last session's switch), the standalone turns the switch off (`r->enableEngine(0)`), and the
PortAudio callback writes silence instead of the dry input while the switch is off (upstream passed the dry input
through when off). So it opens the default output, plays nothing, and the input reaches the chain only when the
user switches the power on. The PortAudio stream still opens the input device (opening it with no input channels
would leave no way to turn it on); it is just not used while the switch is off. A small accessor,
`isEngineEnabled()`, is added to the standalone's Ratatouille class for the callback. The setup step checks both
changes. Syntax-checked, not tested on a running system.

Under jackd (PortAudio finds "system"), it runs as a JACK client instead, which upstream leaves unconnected.
patches/ratatouille-jack-outputs.patch connects its mono output `out_0` to the first two physical playback ports
found with `jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)`, never `system:playback_N` names (cf.
packages/g/geonkick/NOTES.md), unless it is already connected. The input is not connected (outputs only, the
maintainer's decision for x42's JACK programs, 2027-01-01). Not tested on a running system. The setup step checks
that the patch is in.

## Licences

LICENSE: BSD-3-Clause (the plugin; SPDX headers). Compiled in: NeuralAmpModelerCore MIT, RTNeural BSD-3-Clause,
FFTConvolver MIT, zita-resampler 1.1.0 GPL-3.0-or-later and Guitarix's gx_resampler GPL-2.0-or-later (so the binaries
are under GPL-3.0-or-later terms as a whole), VeSTige header GPL-2.0-or-later, CLAP headers MIT, libxputty 0BSD with
xdgmime (AFL-2.0 OR LGPL-2.0-or-later), nanosvg (Zlib), stb_truetype (MIT OR Unlicense) and the embedded Roboto
Condensed fonts (Apache-2.0). Eigen (MPL-2.0) and nlohmann/json (MIT) come from the system packages. The licence
files in the tarball are installed.

## Add-on

files/org.fenriros.plugins.Ratatouille.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 0.9.12 r1 (2027-01-02, the maintainer): ratatouille-input-off.patch, the standalone starts with its input off (no
  release bump: not built yet). Not built.
- 0.9.12 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
