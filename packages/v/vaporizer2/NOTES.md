# vaporizer2

VAST Dynamics' Vaporizer2: a hybrid wavetable / additive / subtractive synthesizer and sampler with a wavetable
editor, 780+ wavetables and 450+ factory presets. JUCE 7.0.9, CMake. Built here: the standalone program
(`VASTvaporizer2`), and the LV2, VST3 and CLAP plugins (`VASTvaporizer2.lv2`, `.vst3`, `.clap`).

## Source

Release v3.5.0 (2024-03-02) is the latest release (v3.4.8 was a pre-release). The release's assets are Windows and
macOS installers only, so the source is the tag's archive (240 MB, most of it presets, wavetables and upstream's
"Test Cases", which are not installed), plus its git submodules at the commits v3.5.0 records, each a `source`
entry: JUCE d054f0d1 (its tag 7.0.9), clap-juce-extensions 54d83e12 with its own submodules clap 41964fa3 and
clap-helpers 41e10864, muFFT 47bb0865, AnaMark-Tuning-Library 9d616014. The AAX_SDK, VST_SDK and asiosdk
directories are empty placeholders; fftw-3.3.10 holds only Windows/macOS build scripts (Linux uses the system's
libfftw3f through pkg-config). Nothing is downloaded at build time (JUCE builds its juceaide helper from the tree).

## Decisions

- **Formats**: upstream's list on Linux is VST3, Standalone, LV2 (AU is macOS only) plus CLAP through
  clap-juce-extensions; all built. VST2 and AAX are not: they need Steinberg's VST2 SDK / Avid's AAX SDK, which
  upstream itself calls "non FOSS build".
- **CPU (x86-64 baseline)**: upstream's BUILD_AVX option adds no compiler flag on Linux; it only defines
  SSE_AVX=AVX, which the code reads nowhere except for the version label. BUILD_AVX=OFF labels the build "SSE2",
  which is what it is. The code's own intrinsics are SSE/SSE2 except two: `_mm_hadd_ps` (SSE3) in
  VASTSSEHelper.h's vec4 (never used) and in VASTDecimator.cpp's macOS-only branch, and an AVX2 gather block in
  VASTWaveTable.cpp that is commented out upstream. JUCE 7 uses SSE2 only unless the compiler targets more; muFFT
  is compiled in its generic C form (its SSE/AVX kernels are not in the source list). So plain -march=x86-64; no
  change needed. Checked by reading the code, not by building.
- **musl/libc++ (JUCE 7.0.9)**: the same changes as the vitalium recipe makes to JUCE 6 and JUCE 8 makes itself:
  `<execinfo.h>` only where it exists, plain `stat` instead of glibc's `stat64`, the language from $LANG instead of
  glibc-only nl_langinfo keys; the unused AudioPluginInstance template constructor that clang 19+ rejects is
  removed; `-include type_traits` for std::alignment_of_v. Checked on 2027-01-01 on this machine (musl, clang,
  libc++): juce_core.cpp compiles after the seds and stops at `execinfo.h` before them; juce_audio_basics,
  juce_audio_formats and juce_dsp compile with `-include type_traits` (syntax check). The X11/ALSA/FreeType modules
  could not be checked here (no such headers on the host).
- **-latomic** removed from the link (this system has no libatomic; compiler-rt covers what x86_64 needs), as the
  audacity recipe does.
- **rundeps**: JUCE 6+ opens libX11, libXext, libXcursor, libXinerama, libXrender and libXrandr with dlopen
  (juce_XSymbols_linux.h), which the library scan misses: listed as rundeps (2027-01-01, coordinator's rule), with
  pipewire-libs for JUCE's JACK device type.
- **LTO**: JUCE's `juce_recommended_lto_flags`, which upstream links, add -flto to Release builds; left as upstream
  (as dexed). If the link fails, drop that line from CMakeLists.txt with a sed.
- **Fonts (licence)**: the UI compiles in eight fonts (VASTvaporizer/Resources/Fonts). Open Sans is Apache-2.0.
  The other three families have no licence that lets a distribution ship them:
  - SF UI Display (name table: "© 2014/2015 Apple Inc.", "Use of the Apple San Francisco Font is subject to the
    License Agreement for the Apple San Francisco Font"; that agreement allows use only for Apple platforms),
  - Trade Gothic LT ("Copyright (c) 1989, 1992 Adobe Systems Incorporated. All Rights Reserved. Trade Gothic is a
    trademark of Linotype-Hell AG"; a commercial font),
  - Alte Haas Grotesk ("Copyright (c) 2007 by Yann Le Coroller. All rights reserved."; distributed by its author
    as freeware, but no licence text grants redistribution).
  Upstream's README: "To the best of our knowledge the true type fonts ... are freeware and can be distributed."
  The recipe copies Open Sans Regular/Bold over those six files before the build (same file names, so the code's
  BinaryData names are unchanged). Effect: the UI's labels are drawn in Open Sans; text widths differ, so a label
  may sit differently. **Maintainer's call** if Alte Haas Grotesk should stay (drop it from the loop in setup).
- **Presets, wavetables, noises**: installed by upstream's CMake rule to /usr/share/Vaporizer2 (Presets 680 MB,
  Tables 292 MB, Noises 10 MB: about 1 GB installed), where the plugin looks on Linux
  (VASTAudioProcessor.cpp: CMAKE_INSTALL_FULL_DATAROOTDIR "/Vaporizer2", else /usr/share/Vaporizer2). They are in
  the GPL-3.0 repository with no separate licence.

## Default audio (standalone)

The standalone is JUCE's StandaloneFilterWindow (no custom app). JUCE 7.0.9 lists device types ALSA, then JACK
(juce_AudioDeviceManager.cpp), and its ALSA type lists "default" first for output and input
(juce_ALSA_linux.cpp: "make sure the default device is listed first"). ALSA's "default" PCM is PipeWire, so
Vaporizer2 plays to the desktop's default output with no change. JACK (PipeWire's libjack, JUCE_JACK=1 upstream)
is the other choice in the settings. MIDI inputs are ticked once in the same dialog (JUCE does not open them by
itself on Linux).

## Desktop entry (files/vaporizer2.desktop)

Upstream ships none for Linux. Name=Vaporizer2, GenericName=Wavetable Synthesizer, Exec=VASTvaporizer2,
Icon=vaporizer2 (upstream's 394x394 logo, VASTvaporizer/Resources/logokreisvdalpha.png, in /usr/share/pixmaps: not a
hicolor size), Categories=AudioVideo;Audio;Music;Midi;, Keywords=synthesizer;synth;wavetable;sampler;music;MIDI;
instrument;plugin;.

## AppStream add-on (files/org.fenriros.plugins.Vaporizer2.metainfo.xml)

Extends `ardour9` (LV2/VST3 instruments), `carla` (LV2, VST3, CLAP) and `lmms` (LMMS 1.2.2 hosts LV2 and VST3
through its Carla Rack/Patchbay instruments; the lmms recipe builds WANT_CARLA=ON). Keywords synthesizer, synth,
plugins, instrument, wavetable, sampler, lv2, vst, clap, midi.

## Licences

- Vaporizer2: GPL-3.0 (LICENSE; README "free software under GPL3"; the files name no version choice, so
  GPL-3.0-only). VASTvaporizer/InstallerFiles/license.txt is the old binary installers' no-redistribution licence;
  it does not cover the source release and is not installed.
- JUCE 7.0.9: GPL-3.0 (its open-source option; JUCE 7 is GPLv3 or commercial). Bundled in JUCE: VST3 SDK
  (GPL-3.0 option of Steinberg's dual licence), LV2 SDK (lilv/serd/sord/sratom, ISC), zlib (Zlib), pnglib (Libpng).
- clap, clap-helpers, clap-juce-extensions, muFFT, AnaMark Tuning Library: MIT.
- FFTW (linked, system package): GPL-2.0-or-later.
- Fonts built in after the recipe's change: Open Sans, Apache-2.0.

## History (newest first)

- 3.5.0 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
