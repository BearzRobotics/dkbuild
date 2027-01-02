# sfizz

sfizz (SFZTools): a sample player for SFZ instruments (the SFZ format: text files that map WAV/FLAC/OGG samples to
keys, velocities and controllers). This recipe is the library and its command-line programs:

- `libsfizz` (C and C++ API, `sfizz.h`, `sfizz.hpp`, `sfizz.pc`): shared in `sfizz-libs`, static in `sfizz-static`,
  headers and pkg-config in `sfizz-devel` (the default split).
- `sfizz_jack`: a JACK client that plays an .sfz file from MIDI (`sfizz_jack file.sfz`; commands on standard input).
- `sfizz_render`: renders a MIDI file through an .sfz instrument to a WAV file.

The LV2 and VST3 plugins are a separate upstream project and recipe: `sfizz-ui` (packages/s/sfizz-ui).

## Source

Release 1.2.3 (2024-01-14; GitHub sfztools/sfizz), the latest stable. 2.0.0-rc1 (2026-12-30) is a pre-release and
upstream publishes nightlies; not used (releases only). The release asset `sfizz-1.2.3.tar.gz` is the git tree with
every submodule (19 MB); GitHub's tag archive lacks them.

## Decisions

- **System libraries where the build offers them**: abseil-cpp (20260526, `SFIZZ_USE_SYSTEM_ABSEIL`), pugixml,
  SIMDe, cxxopts. abseil forces C++17 (`CMAKE_CXX_STANDARD=17`; sfizz's own CMake warns that a C++17 abseil with
  sfizz's default of 14 fails, as Arch found) and needs `#include <absl/strings/str_cat.h>` in Synth.cpp and
  ModMatrix.cpp (Arch's patch for abseil 20240116, as two seds). Bundled because FenrirOS has no package or the build
  has no switch: ghc::filesystem (the tree's `ghc` is the Haskell compiler), kissfft, st_audiofile with its decoders
  (dr_wav/dr_flac/dr_mp3, stb_vorbis, libaiff, WavPack: added with add_subdirectory, no system switch), hiir, spline,
  tunings, cpuid, cephes, atomic_queue, jsl, fmidi, threadpool. `SFIZZ_USE_SNDFILE` stays off (upstream's default):
  st_audiofile's own decoders read WAV, FLAC, OGG, MP3, AIFF and WavPack; libsndfile would lose WavPack.
- **atomic_queue with clang 20+**: `Base::template do_pop_any(...)` without a template argument list is an error
  (`-Wmissing-template-arg-list-after-template-kw`); the keyword is dropped by a sed.
- Checked on 2027-01-01, without a build: every `src/sfizz/**/*.cpp` and `clients/*.cpp` of the release compiles with
  `clang++ -std=c++17 -march=x86-64 -msse2 -fsyntax-only` (clang 23, libc++) against abseil 20260526's headers, SIMDe
  0.8.4, cxxopts 3.3.1 and pugixml 1.16 after the three seds (Synth.cpp and ModMatrix.cpp fail before the include
  sed, six files before the atomic_queue sed). Linking, tests and running have not been tried.
- **SIMD (x86-64 baseline)**: upstream adds `-msse2` to everything (in the baseline). The AVX code (HelpersAVX.cpp,
  ResonantStringAVX.cpp, ResonantArrayAVX.cpp) is compiled with `-mavx` per file and chosen at run time: SIMDHelpers.cpp
  and effects/Strings.cpp call the AVX versions only when `cpuid` reports AVX (`info.has_avx()`). Nothing is compiled
  for AVX outside those three files, so the packages run on any x86-64 CPU. (The usual caveat of per-file `-mavx`: an
  inline function from a header used in those files could be emitted with AVX instructions and chosen by the linker
  for the whole library; not seen, not checked in the objects.)
- **LTO off** (`ENABLE_LTO=OFF`; upstream turns it on for Release): our flags decide optimisation, and the static
  library must hold machine code, not LLVM bitcode.
- **The static library.** Upstream builds `libsfizz.a` (target sfizz_static) but installs only libsfizz.so; that
  archive holds only the API's two files (sfizz_wrapper.cpp, sfizz.cpp), while the engine is in the internal static
  libraries (sfizz_internal, parser, messaging, import, spin_mutex, st_audiofile, aiff, wavpack, kissfft, cephes,
  cpuid, hiir designer, spline, tunings, filesystem_impl, ...). The install step reads the archives libsfizz.so is
  linked from (its `LINK_LIBRARIES` in build/build.ninja) and joins them with libsfizz.a into one
  `/usr/lib/libsfizz.a` (`llvm-ar qcsL`), checked for `sfizz_create_synth` and `sfz::Synth::Synth()`. The system
  libraries of that link line (abseil's, pugixml, pthread) become `Libs.private` in sfizz.pc, so
  `pkg-config --static --libs sfizz` gives a complete link line. Not tried: linking a program against it.
- **Tests**: `SFIZZ_TESTS=ON` with the Catch2 v2 single header bundled in tests/catch2 (the system's Catch2 is v3,
  another API). The tests open `tests/TestFiles/...` relative to the working directory, so the check step runs
  `build/library/bin/sfizz_tests` from the top of the source (Arch links `tests` next to its build directory for the
  same reason).
- OpenMP: sfizz's CMake uses it (for SIMDe's `#pragma omp simd`) only if `find_package(OpenMP)` finds it; no
  build dependency names libomp, so it is not used.

## Default audio output

`sfizz_jack` is a JACK client. Under PipeWire (pipewire-libs' libjack.so.0) it runs without jackd. Upstream connects
nothing unless `--jack_autoconnect` is given, and then takes the first two physical playback ports of any type.
The recipe makes autoconnect the default (the user, 2027-01-01: apps use the default audio output; as x42-plugins'
JACK programs), asks for audio ports only (a MIDI port listed first would refuse an audio connection) and uses the
first port twice on a mono device (upstream would pass NULL as the second). PipeWire's libjack lists the default
sink's ports first (pipewire-jack port_compare_func, cf. guitarix/NOTES.md), so the two outputs go to the default
output's FL and FR. `--jack_autoconnect=false` turns it off; the man page says so. With autoconnect on and no
physical playback port at all (no sound card), sfizz_jack exits with "No physical output ports found", as upstream
does with the flag. Its MIDI input is not connected (the user connects a keyboard in qpwgraph or Carla). Not tested
on a running system.

No desktop entry (a command-line program); no AppStream file (the plugins' add-on is in sfizz-ui).

## Licences

- sfizz: BSD-2-Clause (LICENSE). st_audiofile: BSD-2-Clause.
- Bundled in the library and programs: dr_libs (Unlicense OR MIT-0), stb_vorbis (MIT OR Unlicense), libaiff (MIT),
  WavPack (BSD-3-Clause), ghc::filesystem (MIT), atomic_queue (MIT), tunings (MIT), jsl (BSL-1.0), fmidi (BSL-1.0,
  sfizz_render only), threadpool (Zlib, header), spline (BSD-3-Clause), kissfft (BSD-3-Clause), cpuid
  (BSD-3-Clause), hiir (WTFPL), cephes (no licence of its own; its author's e-mail in external/cephes/LICENSE.txt
  permits inclusion in a BSD-licensed package: LicenseRef-Cephes). The unused bundled abseil (Apache-2.0) and SIMDe
  (MIT) are not compiled; Catch2 (BSL-1.0) only in the test program, not installed.
- The system's abseil-cpp (Apache-2.0), pugixml (MIT) are linked dynamically.
- Every bundled licence file is installed in /usr/share/licenses/sfizz.

## History (newest first)

- 1.2.3 r1 (2027-01-01, the user: Ardour plugins like Sfizz and Geonkick): written. Not built.
