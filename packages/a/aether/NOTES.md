# aether

Aether (Dougal Stewart): an algorithmic reverb LV2 plugin based on Valdemar Erlingsson's Cloud Seed (the same
algorithm as cloudreverb), with its own OpenGL interface (pugl + NanoVG). Stereo in, stereo out; early reflections,
late diffusion, modulation, a built-in spectrum analyser. CMake. Built here: the LV2 bundle
/usr/lib/lv2/aether.lv2 (URI http://github.com/Dougal-s/Aether, DSP and X11/OpenGL UI). LV2 only upstream: no
VST3, CLAP or standalone, so no default-audio question (the host routes its audio).

## Source

Tag v1.2.1 (2021-08-14), the latest release; the repository is quiet since 2023 (docs/audio-plugins.md:
"unmaintained"). The tag archive, with the submodules it records as further sources: extern/nanovg (077b65e0) and
extern/pugl (9fd2cd2c, 2021-01). extern/glad (a generated OpenGL loader) is in the tree itself.
extern/googletest and extern/benchmark are not fetched: the tests use the system GoogleTest and the benchmarks are
off.

## Build choices

- **Tests on** (BUILD_TESTS): upstream's GoogleTest suite (rng, lfo, common, diffuser, output: the DSP run on
  silence). The `add_subdirectory(extern/googletest)` line is deleted by a sed so the 2021 submodule is not needed;
  the tests' `gtest gtest_main` then link as -lgtest -lgtest_main from gtest-devel (1.18).
- **-Werror** stays (upstream's choice for aether_dsp and aether_ui). Checked on the host with clang 23.1.8
  (musl, libc++, `-std=c++20 -march=x86-64 -O3 -fsyntax-only` with upstream's exact warning flags and -Werror,
  against lv2 1.18, libX11, libglvnd and glu headers from repo/): every DSP and UI source, the tests, glad, nanovg and
  pugl's implementation.c/x11.c/x11_gl.c compile with no warning. A newer clang could add warnings; if a build stops
  on one, removing -Werror is the smallest fix.
- **glu-devel**: pugl's gl.h (this pugl commit) includes <GL/glu.h>; found by the syntax check.
- CPU: no -march or SIMD flags; `_mm_setcsr` (flush denormals) is SSE, in the x86-64 baseline. Upstream's -O3 for
  Release stays.
- No install rule upstream: the recipe copies build/aether.lv2 (both .so, manifest.ttl, aether.ttl, the Roboto
  fonts and their licence).

## AppStream add-on (files/org.fenriros.plugins.Aether.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Licences

Aether: MIT (LICENSE.md). pugl: ISC (COPYING). NanoVG: Zlib (LICENSE.txt). Roboto fonts: Apache-2.0
(resources/fonts/LICENSE.txt). glad 0.1.34's generated loader: its generator puts the output under "Public Domain,
WTFPL or CC0" (CC0-1.0 taken); its khrplatform.h is Khronos' MIT-style licence. GoogleTest (BSD-3-Clause): tests only.

## History (newest first)

- 1.2.1 r1 (2027-01-02, the user: every plugin for the audio apps): written. Not built.
