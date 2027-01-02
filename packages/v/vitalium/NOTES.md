# vitalium

Vitalium: Matt Tytel's Vital (a spectral warping wavetable synthesizer) as ported and renamed by DISTRHO (falkTX)
in DISTRHO-Ports, with the login, download and account code removed (commits "Patch code to remove login,
download, auth, etc", "remove expired dialog"; built with -DNO_AUTH=1). Plugin formats only: LV2
(/usr/lib/lv2/vitalium.lv2), VST2 (/usr/lib/vst/vitalium.so, built against JUCE's own VST interface header, no
Steinberg SDK) and VST3 (/usr/lib/vst3/vitalium.vst3). DISTRHO-Ports builds no standalone program, so there is no
desktop entry (and preset packs cannot attach an AppStream add-on to a Vitalium app entry: there is none).

## Why not "Vital"

Vital's own source (github.com/mtytel/vital, GPL-3.0) has no releases or tags, and its README restricts what may be
done under its name: "Do not use the name "Vital", "Vital Audio", "Tytel" or "Matt Tytel" for marketing or to name any
distribution of binaries built with this source", "Do not connect to any web service at https://vital.audio, ...
from your own builds", and "Do not distribute the presets that come with the free version of Vital. They're under a
separate license that does not allow redistribution." Vitalium is a release (DISTRHO-Ports tag), has another name,
no web service code (checked: no vital.audio URL is used; the only mention is a metadata string in exported
wavetable files), and no Vital presets. The package ships no Vital factory presets.

## Source

DISTRHO-Ports tag 2021-03-15 (GitHub release of the same name, the latest; the master branch has later work but no
release). Vitalium in it is Vital 1.0.6 (JucePluginCharacteristics.h) on DISTRHO's JUCE 6.0.7 (libs/juce-current,
with DISTRHO's patches already applied in the tree). Meson; `-Dplugins=vitalium` selects it, and the build step builds
only Vitalium's three targets (ports/vitalium.lv2, ports/vitalium.so, ports/vitalium.vst3): a plain `ninja` would also
compile the JUCE 5 "legacy" libraries (juce-legacy, juced, drowaudio), which meson defines whatever the plugin
selection and Vitalium does not use. `meson install --no-rebuild` then installs what was built.

## Source changes (all in the setup script, each with a check; JUCE's files are CRLF)

- juce_core.cpp / juce_SystemStats.cpp: <execinfo.h> only if it exists (musl has none); without it the stack trace
  says "(no stack trace on this system)" (as JUCE 8 and the libopenshot-audio recipe).
- juce_posix_SharedCode.h: `struct stat64` only with glibc (musl 1.2.4+ provides it only with _LARGEFILE64_SOURCE), as
  JUCE 8 and the carla recipe.
- juce_linux_SystemStats.cpp: getUserLanguage/getUserRegion use glibc-only _NL_IDENTIFICATION_* keys; elsewhere the
  language from $LANG and an empty region, as JUCE 8 does without glibc.
- juce_AudioPluginInstance.h: a template constructor taking `short[][2]` calls an AudioProcessor constructor that does
  not exist; clang 19+ rejects it even unused (later JUCE removed it). Removed.
- CXXFLAGS `-include type_traits`: libc++ does not bring <type_traits> in where JUCE 6.0.7 uses std::alignment_of
  (juce_AudioSampleBuffer.h) and std::result_of (juce_WaveShaper.h).
- patches/system-presets.patch (ports/vitalium/source/common/load_save.cpp, LoadSave::getDirectories; the maintainer,
  2027-01-01): Vitalium reads presets, wavetables, skins, samples and LFOs only from the user's data directory
  (~/.local/share/vitalium, or $XDG_DATA_HOME/Vitalium) and its sub-folders (<pack>/Presets, <pack>/Wavetables, ...).
  The patch adds the sub-folders of /usr/share/vitalium, scanned the same way, after the user's (the user's folders come
  first in the browser lists and in next/previous preset). The user data directory no longer has to exist for the
  system packs to show. Saving is unchanged: getUserPresetDirectory() and the other save paths are
  <data dir>/User/..., not getDirectories(). Deleting a packaged preset from the browser fails (read-only), as intended.
  The setup script greps for the added line.

How these were checked (2027-01-01, no package build): with clang 23.1.8 and libc++ on this machine, and the -devel
packages' headers from repo/ (alsa, fftw, freetype, libglvnd, X11), every JUCE module Vitalium's build compiles, all
nine Vitalium source files, and JucePluginMain/JucePluginUtils for LV2, VST2 and VST3 pass `clang++ -fsyntax-only`
with the meson flags (-std=gnu++14, -march=x86-64, -ffast-math, -Ofast, -Wall) after the changes above (before them:
execinfo.h, alignment_of, result_of and the AudioPluginInstance error). `meson setup -Dplugins=vitalium` also ran and
defined the three targets. Not checked: code generation, linking (-Wl,--no-undefined), the LV2 .ttl generation (it loads the built
plugin at build time), running it.

## CPU flags

Vital's SIMD layer (synthesis/framework/poly_values.h) picks SSE2 when `__SSE2__` is defined (always on x86-64),
NEON on ARM, and AVX2 only if VITAL_AVX2 is defined (never; upstream stops with "AVX2 is not supported yet"). Every
intrinsic used (_mm_* only, no _mm256_*) is SSE or SSE2. DISTRHO's `optimizations` option adds -mtune=generic
-msse -msse2 -mfpmath=sse, all in the baseline; Vitalium adds -Ofast -ftree-vectorize -funroll-loops, and the
plugins -ffast-math (upstream's DSP choices, kept). Our CFLAGS (-march=x86-64) come with them, so nothing beyond
SSE2 is used. The release link flags include -Wl,--strip-all (upstream's).

## Presets

- No Vital presets (see above).
- The "unfa" LV2 preset bank (static-lv2-ttl/Vitalium-unfa.lv2, 17 presets by unfa, added by falkTX on 2021-03-12)
  is installed by the top meson.build whenever Vitalium is built; it states no licence (no file, no commit message),
  so the install step removes it. Maintainer's call if unfa's licence is found.
- Preset packs: separate packages install into /usr/share/vitalium/<pack>/ (vitalium-presets-nahush,
  -mxm40b, -abstractionmage, -christ-offer).

## AppStream add-on (files/org.fenriros.plugins.Vitalium.metainfo.xml)

Extends `ardour9` (Ardour loads LV2, VST2 and VST3) and `carla` (Carla loads LV2, VST2, VST3). Not Audacity (it
hosts effects, not instruments). It also extends `lmms`: LMMS (1.2.2 built with Carla: its Carla Rack and Carla Patchbay instruments host LV2, VST2 and VST3 plugins).

## Licences

- Vital/Vitalium code: GPL-3.0-or-later (file headers). DISTRHO-Ports: "GPLv3" (meson project license).
- JUCE 6.0.7: juce_core ISC, the other modules GPL-3.0 (JUCE 6's open-source option). Bundled in JUCE: VST3 SDK
  (GPL-3.0 option), zlib (Zlib), pnglib (Libpng), jpeglib (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- third_party: concurrentqueue (Simplified BSD or Boost 1.0), nlohmann json (MIT).
- Fonts compiled in: Droid Sans Mono (Apache-2.0, resources/fonts/LICENSE), Lato and Montserrat (OFL-1.1; their
  licence text is not in the tree).
- Installed: the GPL 3 text (ports/swankyamp/LICENSE; doc/GPL.txt in the tree is the GPL 2), concurrentqueue's, the fonts', the VST3 SDK's and pnglib's licence files.

## History (newest first)

- 2021.03.15 r1 (2027-01-01, the user: Ardour plugins; the maintainer: system preset directory): written. Not built.

2027-01-02: rundeps gain the X11 libraries JUCE opens with dlopen at run time (libX11, libXext, libXcursor,
libXinerama, libXrender, libXrandr: juce_XSymbols_linux / juce_linux_X11_Symbols), which the library scan cannot see.
Not built.
