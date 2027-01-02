# impulseloader

ImpulseLoader: Hermann Meyer's (brummer10, Guitarix) mono impulse-response loader, an LV2 plugin
(/usr/lib/lv2/ImpulseLoader.lv2) with an X11/Cairo UI drawn with his libxputty toolkit. It loads a WAV/AIFF/CAF IR
file (a guitar cabinet, a room), resamples it to the session rate and convolves the input with it (HiFi-LoFi's
FFTConvolver); dry/wet, input gain, normalisation. The IR is loaded by the LV2 worker. A stereo version is a separate
project (ImpulseLoaderStereo.lv2), not packaged here. docs/audio-plugins.md said "LV2/CLAP"; v0.4 builds only LV2.

## Source

v0.4 (2025-02-13) is the newest release. Its asset ImpulseLoader.lv2-v0.4-src.tar.xz is the tag with both submodules
in place: libxputty at 9775b748 and FFTConvolver at f2cdeb04, the commits the tag records. libxputty is compiled in as
a static library, not packaged on its own (each brummer10 project pins its own commit).

## Licences: an open question

The repository has no licence file. The plugin's files say `SPDX-License-Identifier: BSD-3-Clause`
(DSP/fftconvolver.*, DSP/ParallelThread.h), lv2_plugin.cc and libxputty 0BSD; FFTConvolver is MIT (COPYING.txt,
installed); DSP/gx_resampler.* (Guitarix) GPL-2.0-or-later and the bundled zita-resampler 1.1.0 GPL-3.0-or-later,
both compiled into the plugin, so the plugin as a whole is under GPL-3.0-or-later terms; libxputty's xdgmime is
AFL-2.0 OR LGPL-2.0-or-later. These are compatible. docs/audio-plugins.md lists ImpulseLoader under "Licence doubts"
only because the licence is stated in SPDX headers without a licence file: the recipe is written, and the maintainer
decides before it is published. BSD-3-Clause asks for its text with binaries; no copy of it is in the tarball, so none
is installed (the headers carry the identifier only).

## Build choices

- `make SSE_CFLAGS= STRIP=true INSTALL_DIR=/usr/lib/lv2`: the makefile adds -msse3 -mfpmath=sse -mfxsr from
  /proc/cpuinfo (the build machine); empty, our CFLAGS decide (-march=x86-64; SSE2 is baseline and FFTConvolver enables
  its SSE code from __SSE__ by itself). STRIP=true leaves stripping to the packager; INSTALL_DIR because the makefile
  chooses /usr/lib/lv2 only when `whoami` says root.
- libxputty embeds its PNG images with `xxd -i` (hostdep vim-xxd; its Makefile finds it with `which`); with xxd no
  `ld -r -b binary` is needed (that is what lld cannot do; xtuner's older libxputty needs ld.bfd).
- libc++: FFTConvolver/Utilities.h includes <xmmintrin.h> inside `namespace fftconvolver`; clang's xmmintrin.h pulls
  in <stdlib.h>, whose libc++ version then fails inside the namespace. A sed includes it once at file scope before the
  namespace (its include guard empties the inner one). Checked with clang++ -fsyntax-only against libc++ and the
  repository's headers (FFTConvolver, ImpulseLoader.cpp) and clang -fsyntax-only for libxputty (only the generated
  image header missing, which the build makes).
- The makefile links with -Wl,--exclude-libs,ALL and -fstrength-reduce (clang ignores the latter with a warning).

## Add-on

files/org.fenriros.lv2.ImpulseLoader.metainfo.xml extends ardour9, carla, lmms, org.audacityteam.Audacity,
org.audacityteam.Audacity3 and org.zrythm.Zrythm. Audio is routed by the host; there is no standalone program.

## History (newest first)

- 0.4 r1 (2027-01-01, the user: every plugin for the audio apps): written; the licence question above is open. Not
  built.
