# neuralrack

NeuralRack: Hermann Meyer's (brummer10, Guitarix) guitar rack: a pedal slot and an amp slot, each loading a neural
model (Neural Amp Modeler .nam A1/A2, or AIDA-X .json/.aidax, through Mike Oliphant's NeuralAudio engine), a movable
EQ, and a stereo cabinet stage with two impulse-response loaders (which also take .nam "outboard" profiles);
resampling when a model or IR expects another sample rate, optional buffered mode. Built here: LV2
(/usr/lib/lv2/Neuralrack.lv2, X11/Cairo UI drawn with libxputty), CLAP (/usr/lib/clap/NeuralRack.clap), VST2
(/usr/lib/vst/NeuralRackvst.so, VeSTige header), VST3 (/usr/lib/vst3/NeuralRackVST3.vst3, DPF's travesty headers) and
the standalone program /usr/bin/Neuralrack with a desktop entry. No models or IRs are shipped upstream (cf.
ratatouille-lv2/NOTES.md).

## Source

v0.4.1 (2026-08-03) is the newest release. Its asset NeuralRack-v0.4.1-src.tar.xz (8.1 MB) is the tag with all
submodules in place: libxputty, NeuralAudio (with NeuralAmpModelerCore, RTNeural, math_approx) and FFTConvolver. The
neural code is compiled into the plugin as a static library (not packaged on its own).

## Build choices

- **System Eigen and nlohmann/json**: NeuralAmpModelerCore's Dependencies/eigen (5.0.1) and Dependencies/nlohmann
  (3.12.0), and RTNeural's modules/Eigen (3.4.90) and modules/json (3.11.1), become links to /usr/include/eigen3 and
  /usr/include/nlohmann (the makefile puts NeuralAmpModelerCore's on the include path; RTNeural includes
  "../modules/json/json.hpp").
- **CPU flags**: `make SSE_CFLAGS=` overrides libxputty/Build/Makefile.base's /proc/cpuinfo probe (-msse3, -mfxsr,
  -march=x86-64-v3 or -v2), as in ratatouille-lv2; plain -march=x86-64 from our CFLAGS.
- **libc++**: FFTConvolver/Utilities.h's <xmmintrin.h> inside its namespace, the same sed as impulseloader.
- **musl**: the standalone's `jack_available()` probe assigns to `stderr` to hide libjack's messages; musl's stderr
  is `FILE *const`. Kept for glibc only (the messages are printed here).
- `AR=llvm-ar` (LTO bitcode objects in static archives), `STRIP=true` (the packager strips).
- Install paths given on the command line (the makefile picks /usr/lib/... only as root). The standalone, its
  desktop file and SVG icon are installed by the recipe (upstream does that only as root). The desktop file gets
  Keywords=guitar;amp;amplifier;neural;NAM;cabinet;impulse response;.
- The standalone's PortAudio code (standalone/xpa.h) is for Windows only; on Linux it has JACK and an ALSA fallback.

Checked on 2027-01-02 on this machine (clang, libc++, musl) with headers extracted from the repository's packages:
NeuralAudio, RTNeural, NeuralAmpModelerCore, the LV2 plugin and FFTConvolver compile (-fsyntax-only) after the setup
step; the standalone (with the patch, JACK and ALSA) compiles except for the names from libxputty's generated
resource headers, which only the build makes. CLAP, VST2, VST3 and the C UI were not checked.

## Default audio (standalone)

The standalone opens a JACK client when one can connect (PipeWire's libjack: always, under PipeWire), else ALSA's
"default" PCM for capture and playback (PipeWire again, or the card). As a JACK client it restores the connections it
saved at its last exit and otherwise connects nothing. patches/neuralrack-jack-outputs.patch: when neither output is
connected after that, it connects `out_0` and `out_1` to the first two physical playback ports found with
`jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)`, never `system:playback_N` names (cf.
packages/g/geonkick/NOTES.md): PipeWire lists the default sink's ports first. The input is not connected (outputs
only, the maintainer's decision for x42's JACK programs, 2027-01-01); the user connects the guitar input once and
NeuralRack saves it. The ALSA fallback opens the default capture and playback devices (upstream, unchanged). Not
tested on a running system.

## Licences

LICENSE: BSD-3-Clause. Compiled in: NeuralAudio MIT, NeuralAmpModelerCore MIT, RTNeural BSD-3-Clause, math_approx
BSD-3-Clause, FFTConvolver MIT, zita-resampler 1.1.0 GPL-3.0-or-later and gx_resampler GPL-2.0-or-later (the binaries
are under GPL-3.0-or-later terms as a whole), VeSTige GPL-2.0-or-later, travesty (DPF's VST3 C headers) ISC, CLAP
headers MIT, libxputty 0BSD with xdgmime (AFL-2.0 OR LGPL-2.0-or-later), nanosvg Zlib, stb_truetype (MIT OR Unlicense),
Roboto Condensed fonts Apache-2.0. Eigen (MPL-2.0) and nlohmann/json (MIT) come from the system. Licence files
installed.

## Add-on

files/org.fenriros.plugins.NeuralRack.metainfo.xml extends ardour9, carla, lmms, org.rncbc.qtractor,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 0.4.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
