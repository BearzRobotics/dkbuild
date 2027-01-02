# uhhyou-plugins

Uhhyou Plugins by Takamitsu Endo (ryukau): 43 VST3 plugins built from one CMake tree with Steinberg's VST3 SDK and
VSTGUI. Effects: AccumulativeRingMod, BasicLimiter, BasicLimiterAutoMake, CombDistortion, EsPhaser, FDN64Reverb,
FeedbackPhaser, FoldShaper, L3Reverb, L4Reverb, LatticeReverb, LongPhaser, MatrixShifter, MiniCliffEQ, ModuloShaper,
NarrowingDelay, OddPowShaper, OrdinaryPhaser, ParallelComb, ParallelDetune, PitchShiftDelay, RingModSpacer, SevenDelay,
SoftClipper, SpectralPhaser, UltrasonicRingMod. Instruments: ClangCymbal, ClangSynth, CollidingCombSynth, CubicPadSynth,
DoubleLoopCymbal, EnvelopedSine, FDNCymbal, GenericDrum, GlitchSprinkler, IterativeSinCluster, LightPadSynth,
MaybeSnare, MembraneSynth, SyncSawSynth, TrapezoidSynth, UltraSynth, WaveCymbal. Installed: `/usr/lib/vst3/<Name>.vst3`
and the 808 factory presets in `/usr/share/vst3/presets/Uhhyou/`. GrowlSynth's folder is in the tree, but upstream's
CMakeLists comments it out: not built, as upstream.

## Source

Release UhhyouPlugins0.71.0 (the latest tag; GitHub ryukau/VSTPlugins). The tag's archive has empty submodule folders;
the recipe pins each at the commit the tag records and unpacks it in setup:

- lib/vst3sdk 43b4e36 = Steinberg's tag v3.7.14_build_55 (tag archive), with its submodules at that tag's commits:
  base 823de87, cmake 0d64653, pluginterfaces dd77488, public.sdk b8931a0, vstgui4 b1e8235 (doc, tutorials unused).
- lib/vcl 4c90584: ryukau's fork of Agner Fog's VCL version 2 (branch sse2neon_hack; no releases).
- lib/pocketfft 0fa0ef5 (branch cpp). Upstream's submodule URL is gitlab.mpcdf.mpg.de, which answers automated
  downloads with a bot-check page; the author's GitHub mirror (mreineck/pocketfft) has the same commit.

## Build

The top CMakeLists adds the SDK as a subdirectory and every plugin folder; it sets the SDK's hosting and plugin
examples, the validator run after each plugin and the ~/.vst3 link off itself, so `%cmake` needs no options. The SDK's
moduleinfotool runs at build time to write each bundle's moduleinfo.json. There is no install rule: the bundles in
`build/VST3/Release` are copied.

## Decisions

- **Upstream's Linux patch** (build_instruction.md, ci/ci_ubuntu.sh): `ci/linux_patch/cairographicscontext.patch` on
  VSTGUI's cairo backend (arcs and ellipses), as upstream builds it.
- **libc++/musl fixes** (seds with greps in setup): `stdc++fs` not linked (SMTG_PlatformToolset.cmake); `<exception>`
  in the SDK's threadchecker_linux.cpp (std::terminate). libc++ has no C++17 special math functions, so
  `std::cyl_bessel_i` (the Kaiser window of common/dsp/lightlimiter.hpp, used by ModuloShaper and OddPowShaper) does
  not exist: the header's own branch for Apple's libc++ (a triangular window, upstream's comment says why) is taken
  for libc++ too (`_LIBCPP_VERSION`). The limiter's FIR window is slightly different from upstream's Linux build.
- **VSTGUI standalone library off** (SMTG_VstGuiSupport.cmake forces it on; needs gtkmm 3, not packaged; unused).
- **CPU**: `common/cmake/simd_x86_64_and_aarch64.cmake` compiles CubicPadSynth, EnvelopedSine, EsPhaser and
  IterativeSinCluster with `-mavx` (one fixed instruction set, no run-time dispatch): removed, VCL falls back to its
  SSE2 code. Those four plugins are slower than upstream's binaries on AVX machines; they no longer crash on CPUs
  without AVX. No -march flags anywhere.
- **FFTW**: upstream links prebuilt static `libfftw3f.a` files it commits in lib/fftw3 (Linux, macOS, Windows) and
  their fftw3.h. They are deleted in setup; `common.cmake`'s imported target finds the system's `libfftw3f`
  (fftw-devel) and lib/fftw3/fftw3.h points at /usr/include/fftw3.h. Used by CubicPadSynth, MiniCliffEQ and
  SpectralPhaser. FFTW is GPL-2.0-or-later, compatible with the GPL-3.0 plugins.
- **One package** for the 43 plugins: they share one build (the SDK is built once), one version and one licence.
- **Check**: the SDK's validator on each bundle (no display needed). Not run: nothing was built.
- **Presets** in /usr/share/vst3/presets/Uhhyou (the VST3 system-wide preset folder on Linux).
- No standalone programs, so no default-audio question.

## AppStream add-on (files/org.fenriros.plugins.UhhyouPlugins.metainfo.xml)

Extends the VST3 hosts: `ardour9`, `carla`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`, `element`,
`com.giadamusic.Giada`, `org.audacityteam.Audacity`, `org.audacityteam.Audacity3` (most plugins are effects). Not
`lmms`: VST3 only.

## Checked without a build (2027-01-02)

- `clang++ -std=c++17 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of all 276 plugin and common sources
  and the SDK 3.7.14 Linux sources against the repository's headers, without -mavx and with the system fftw3.h: only
  lightlimiter.hpp's `std::cyl_bessel_i` failed (9 errors in ModuloShaper and OddPowShaper), which the sed above
  addresses; the threadchecker needed `<exception>`.
- The setup script, run on the unpacked sources: every sed and test passes, upstream's patch applies.
- `cmake` configure of the whole tree on the host against the repository's -devel headers: 43 plugin targets, no
  `-mavx`/`-march`, no `stdc++fs`, the imported fftw3 target found through find_library.
- Not checked: compiling with the build root's toolchain, linking, the validator, the plugins' sound.

## Licences

- Uhhyou Plugins: GPL-3.0-or-later (LICENSE.txt, each source file's header).
- VST3 SDK 3.7.14: Steinberg's proprietary licence or GPL-3.0; the GPL-3.0 option is used. VSTGUI: BSD-3-Clause.
- Bundled code listed in License/README.md (installed): VCL (Apache-2.0), pocketfft (BSD-3-Clause), AudioFFT (MIT),
  LambertW (BSD-2-Clause), ghc::filesystem (MIT), nlohmann json (MIT), pcg-cpp (MIT or Apache-2.0), sse2neon (MIT,
  ARM only), JUCE 5/7 snippets (JUCE's GPL-3.0 option, as the
  file says), Tinos font (Apache-2.0). FFTW (system, GPL-2.0-or-later).
- Installed: LICENSE.txt, License/README.md, VST3_SDK-LICENSE.txt, VSTGUI-LICENSE.

## History (newest first)

- 0.71.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
