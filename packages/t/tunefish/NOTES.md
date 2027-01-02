# tunefish

Tunefish 4 (Brain Control, Paynebc; github.com/paynebc/tunefish): a virtual-analog synthesizer written for 64k
demoscene intros, with a polished JUCE editor: two oscillator banks with unison/spread, noise, filters, effects,
a modulation matrix, factory patches (compiled in). One plugin, `Tunefish4` (VST2, `/usr/lib/vst/Tunefish4.so`).
Unmaintained since 2018, complete.

## Source

Release 4.2.0 (tag RELEASE_4_2_0, 2018-05-04, the latest), GitHub's tag archive; JUCE 5.3.0 is in the tree
(src/tunefish4/JuceLibraryCode/modules), built with its Projucer Linux Makefile (Builds/LinuxMakefile). The
tunefish4player library in src/ (for intros) is not built.

## Source changes (setup, each with a check)

The JUCE 5 fixes as in the tal-noisemaker recipe (same JUCE generation, same lines):
- musl has no `<execinfo.h>`: included only where it exists; getStackBacktrace() says so instead.
- `struct stat64` only with glibc (juce_posix_SharedCode.h).
- getUserLanguage()/getUserRegion() use glibc-only `_NL_IDENTIFICATION_*` keys: $LANG and no region elsewhere.
- AudioPluginInstance's unused short[][2] template constructor (clang 19+ rejects it): removed.
- FreeType 2.13's unsigned FT_Outline contours/tags: `const auto*`.
- The Makefile's pkg-config lists lose `webkit2gtk-4.0 gtk+-x11-3.0` (see below).

## Decisions

- **JUCE_WEB_BROWSER=0**: Tunefish has no web view; the Projucer export merely leaves JUCE's default on, which
  compiles WebBrowserComponent against webkit2gtk-4.0 (the libsoup 2 API) and GTK 3. FenrirOS's webkitgtk is the 4.1
  API only (USE_SOUP2=OFF), and a web engine linked into a VST2 plugin would load GTK and WebKit into every host. No
  feature of Tunefish is lost; not listed in docs/disabled-features.md for that reason. libcurl (JUCE's URL class)
  is kept.
- **Flags**: `CONFIG=Release` (-O3 -fpermissive), `TARGET_ARCH=-march=x86-64` instead of the Makefile's
  `-march=native`. Tunefish's SIMD code includes `<smmintrin.h>` but uses SSE/SSE2 intrinsics only (the SSE4.1
  `eSimdBlend` macro is never expanded), so the x86-64 baseline suffices.
- **VST2 only**, as upstream's Linux Makefile: JUCE 5.3's own VST interface header (no Steinberg SDK). The Windows
  and macOS projects also build VST3; JUCE 5.3's VST3 wrapper needs the Steinberg SDK in the tree, which it is not.
  No LV2 (JUCE 5.3 has none). rundeps: the X11 libraries JUCE opens at run time, as tal-noisemaker.
- **Tests**: upstream has none (`!check`). test.toml has Carla's scanner load the plugin.

## AppStream add-on (files/org.fenriros.plugins.Tunefish4.metainfo.xml)

Extends the hosts that load VST2 instruments: `ardour9`, `carla`, `lmms`, `org.rncbc.qtractor`, `org.zrythm.Zrythm`
(Gjallar), `element`.

## Checked without a build (2027-01-02)

After the setup's changes, all 27 compilation units of the Makefile (Tunefish's 11 files and JUCE's 16 unity
files, including the VST2 client) pass `clang++ -fsyntax-only -std=c++11 -fpermissive -fPIC -march=x86-64` (clang 23,
libc++, musl) with the Makefile's defines plus -DJUCE_WEB_BROWSER=0, against the repository's alsa-lib, freetype,
curl, X11/Xext/Xinerama and libglvnd headers: no errors (warnings only: -Wnontrivial-memcall and the like). The
setup script ran on the tarball with every check passing. Not checked: linking, anything at run time.

## Licences

- Tunefish: GPL-3.0-or-later (COPYING, the file headers).
- JUCE 5.3.0: juce_core ISC, the other modules GPL-3.0 (JUCE 5's open-source option); bundled zlib (Zlib), pnglib
  (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause), as in tal-noisemaker. COPYING (GPL 3) is installed.

## History (newest first)

- 4.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
