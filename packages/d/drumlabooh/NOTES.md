# drumlabooh

Drumlabooh (Peter Semiletov; GPL-3.0): a drum machine plugin, the successor of his Drumrox (a DrMr fork). It plays
Drumlabooh kits (text or XML, with layers, round robin, mute groups and synthesized "formula" voices), Hydrogen
kits, SFZ kits and plain folders of one-shots, with a mixer and per-instrument filters, "analog" and "live" knobs.
JUCE 9, CMake. Built here: the stereo plugin `drumlabooh` and the 36-output `drumlabooh-multi`, each as LV2
(/usr/lib/lv2/*.lv2, URIs https://github.com/psemiletov/drumlabooh and …/drumlabooh-multi) and VST3
(/usr/lib/vst3/*.vst3). The kits are the separate package drumlabooh-kits (8 of drum_sklad's 38 kits, chosen by
licence; cf. its NOTES.md).

## Source

Release 15.0.0 (2026-12-31), the latest; the GitHub tag archive. Upstream's CMakeLists.txt downloads JUCE 9.0.7 (the
tag archive, on Linux; Windows builds stay on JUCE 7) and drum_sklad 8.0.0 (the kits) with FetchContent at configure
time. Here JUCE is a source entry, given with FETCHCONTENT_SOURCE_DIR_JUCE (FETCHCONTENT_FULLY_DISCONNECTED on), and
`INSTALLKITS=OFF` leaves the kits to drumlabooh-kits. No source edits.

## Build choices

- **Standalone not installed**: JUCE builds a standalone program for each plugin (FORMATS VST3 Standalone LV2), but
  upstream installs only the LV2 and VST3 bundles, and ships no desktop entry or standalone binary in its releases.
  Followed. (It would be ALSA-only: upstream sets JUCE_JACK=0; JUCE's ALSA type lists "default", i.e. PipeWire,
  first.) So no default-audio change is needed: the plugins' audio is routed by their host.
- **OpenMP**: kits.cpp loads a kit's samples in parallel (`#pragma omp parallel for`), when find_package(OpenMP)
  finds it; openmp-devel (LLVM libomp) is a builddep so it does.
- `JUCE_USE_MP3AUDIOFORMAT=1` (upstream): JUCE's own MP3 decoder, for kits with MP3 samples. JUCE_USE_CURL and
  JUCE_WEB_BROWSER are off upstream: the plugin does not go online.
- JUCE 9.0.7 handles musl itself (execinfo.h with `__has_include`, stat64 and the nl_langinfo keys only with
  __GLIBC__). `kits.cpp` includes `<execution>` (libc++ has it).
- CPU: no -march or SIMD flags upstream; JUCE uses SSE2 only.
- Checked on the host (musl, clang, libc++, `-std=c++17 -march=x86-64 -fopenmp -fsyntax-only`): every Source/*.cpp
  (with a stand-in JuceHeader.h including the JUCE 9.0.7 modules, against the repository's X11/freetype/ALSA
  headers) and resampler.c: no errors.

## Licences

GPL-3.0 (LICENSE; the sources carry no "or later" notice, so GPL-3.0-only here), JUCE 9 AGPL-3.0-only (as every
JUCE 8+ recipe here), pugixml MIT (Source/), David Bryant's resampler BSD-3-Clause (Source/resampler-license.txt),
JUCE's bundled LV2 headers ISC and VST3 SDK MIT.

## History (newest first)

- 15.0.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
- 2027-01-02: builddeps gain libxi-devel and rundeps libxi: JUCE 9 includes X11/extensions/XInput2.h and dlopens libXi.so.6 (found writing sg-323 and the ZL plugins). Not built.
