# helm-synth

Matt Tytel's Helm: a polyphonic subtractive synthesizer (two oscillators plus sub and noise, filters, step
sequencer, arpeggiator, LFOs, drag-and-drop modulation). JUCE 5.0 (bundled, with DISTRHO's LV2 wrapper), plain
Makefiles. Built here: the standalone program, the LV2 plugin and the VST2 plugin.

## Name

`packages/h/helm` is the Kubernetes package manager, and it installs `/usr/bin/helm`. So the package is `helm-synth`
(Arch's name too) and the standalone program is installed as `/usr/bin/helm-synth` (the desktop entry's Exec and the
man page follow). Everything else keeps upstream's names, since nothing else clashes: the LV2 bundle
`/usr/lib/lv2/helm.lv2` (its URI is unchanged, so sessions made elsewhere still find it), `/usr/lib/vst/helm.so`, the
patches in `/usr/share/helm/patches` (the path compiled into the programs), the user's `~/.helm` folder, the desktop
file `helm.desktop` and the icon `helm`. Arch renames all of these with a patch (helm-synth.lv2, ~/.helm-synth, ...);
that breaks LV2 sessions and user patch folders shared with other systems, for no clash here, so it is not done. The
program's `--help` still prints `helm [OPTION...]` (from the application name): cosmetic, left.

## Source

v0.9.0 (2017-07-09), GitHub mtytel/helm, the tag's archive. The repository was archived in 2022 and Matt Tytel's
work moved to Vital; 0.9.0 is Helm's last version. GitHub marks every Helm release "pre-release" (upstream's "beta"),
but 0.9.0 is the project's final version and Debian and Arch ship it as a release, so it counts as the release here
(the "releases only" rule is about not taking unreleased code; nothing newer exists). The tree has JUCE 5.0 (with
DISTRHO's LV2 wrapper and JUCE's own VST2 interface header), mopo (Helm's DSP library), concurrentqueue, and a VST3
SDK that is not used (JucePlugin_Build_VST3=0).

## Build

- `%make CONFIG=Release SIMDFLAGS= standalone lv2 vst`. The top Makefile chooses CPU flags by `uname -m`:
  -msse2 on x86_64 (the x86-64 baseline anyway), `-march=armv8-a -mtune=cortex-a53` (+ NEON/hard-float flags on
  32-bit ARM) on ARM; SIMDFLAGS is set empty on the command line (no source change) so our flags decide. The
  sub-Makefiles still add `-O3 -ffast-math -ftree-vectorize -ftree-slp-vectorize` (clang accepts all of them) and
  `-std=c++11`.
- The LV2 build runs its own `lv2_ttl_generator` on the built `helm.so` (dlopen) to write the .ttl files; no display
  needed.
- **VST2** is built: JUCE 5.0 brings its own clean-room VST2 interface (juce_VSTInterface.h, JUCE's GPL-3.0/commercial
  terms), so Steinberg's withdrawn SDK is not needed. Installed to /usr/lib/vst, as dragonfly-reverb and Arch do.
- The Makefiles' `pkg-config ... libcurl` is dropped (sed, as Arch): JUCE_USE_CURL is off (JUCE's default), so curl
  would be linked and never used.
- `dpkg-buildflags` is not present, so the Makefile's Debian branch is not taken.

## musl / clang / libc++ / FreeType (five seds in setup; JUCE's files have CRLF line ends and the seds keep the \r)

Checked on 2027-01-01 with the host's clang 23.1.8 (musl, libc++, `-std=c++11 -fsyntax-only`, the Makefiles'
defines), with the headers of the tree's own alsa-lib, freetype 2.15, libX11/Xext/Xinerama/Xcursor, libglvnd,
pipewire (jack) and lv2 -devel packages unpacked from repo/ into a scratch directory: before the seds juce_core stops
at `<execinfo.h>` and `_NL_IDENTIFICATION_LANGUAGE`, juce_graphics at FreeType's outline types, juce_audio_processors
(and everything including it) at AudioPluginInstance; after them, every file the three Makefiles compile (the JUCE
modules, the VST2 and LV2 wrappers, mopo, src/ and the standalone's sources, 99 files) passes with no error. Only
src/editor_components/formant_response.cpp fails, and no Makefile compiles it (stale upstream file). Not checked:
linking, and the build itself.

- `<execinfo.h>` (glibc's backtrace()): included, and used by getStackBacktrace(), only where the header exists
  (`__has_include`); on musl getStackBacktrace() returns nothing, as JUCE does on Android. Only crash reports use it.
- `_NL_IDENTIFICATION_LANGUAGE`/`_TERRITORY` (glibc nl_langinfo items) do not exist in musl: without glibc
  (`__GLIBC__` undefined) getUserLanguage()/getUserRegion() read LC_ALL, LC_MESSAGES or LANG ("de_AT.UTF-8" gives
  "de" and "AT").
- FreeType 2.13.3 changed FT_Outline's `contours`/`tags` to unsigned types: JUCE 5's `const short*`/`const char*`
  variables become `const auto*` (what JUCE 6 has).
- AudioPluginInstance's unused template constructor (it calls an AudioProcessor constructor that does not exist) is
  rejected by clang 19+ even uninstantiated: deleted (later JUCE removed it too).
- `struct stat64`/`stat64()`: musl declares them only with `_LARGEFILE64_SOURCE`, added to CPPFLAGS (the Makefiles put
  $(CPPFLAGS) on every compile line).
- Arch's `gcc91` patch (JUCE's own later fix: no non-const references to packed pixel fields) is for GCC 9, which
  refuses such references; clang accepts them (checked with a small test on clang 23), so it is not applied.
- The old Debian packaging (salsa) needs a login now and the Debian pool no longer has Helm; Arch's PKGBUILD
  (extra/helm-synth 0.9.0-10) was the reference: its two patches (gcc91, rename) and the libcurl sed.

## Default audio

Helm's standalone is its own JUCE AudioAppComponent (src/standalone/helm_editor.cpp), not JUCE's standalone plugin
window. JUCE 5.0 lists device types in the order JACK, ALSA (juce_AudioDeviceManager.cpp), and the first type is the
current one. So with no saved settings Helm opens JACK first: PipeWire's libjack.so.0 (dlopen; pipewire-libs in
rundeps). JUCE 5's JACK "devices" are JACK clients in the order jack_get_ports() gives their ports, and PipeWire's
libjack lists the default device's ports first, so Helm's output is the default sink's client, and Helm connects its
two outputs to that client's ports itself. If JACK gives no device (no PipeWire running), Helm's editor tries the
other device types in turn: ALSA, whose list starts with "default" (PipeWire's ALSA plugin here). Either way the
system default; nothing to change. All MIDI inputs are enabled at start. Settings the user picks are saved in
~/.helm.

Not checked at run time (nothing was built).

## Desktop entry (standalone/helm.desktop)

Name=Helm; Comment=A free polyphonic synth with a lot of modulation; GenericName=Synth; Categories=Audio;AudioVideo;;
Icon=helm; MimeType=text/helm;; Exec changed from helm to helm-synth (sed, grep); no Keywords upstream: the recipe
adds `Keywords=synthesizer;synth;music;MIDI;plugin;`. Icons 16 to 512 from images/ (hicolor, name `helm`; the 64x64
one is the 32 @2x image, as upstream's Makefile does). No AppStream metainfo upstream.

## AppStream add-on (files/org.fenriros.plugins.Helm.metainfo.xml)

Extends `ardour9` (Ardour loads LV2 and Linux VST2) and `carla` (LV2, VST2). Not Audacity: Helm is an instrument.
Not LMMS (its stable 1.2.2 loads no LV2 and no native Linux VST2).

## Presets

The 274 factory patches (patches/Factory Presets: Arp, Bass, Chip, Harsh, Keys, Lead, Pad, Percussion, SFX) are in
the release and installed to /usr/share/helm/patches, where the program and plugins look. Each patch names its
licence and author in its own "license" field: 269 are CC-BY-4.0, 5 are GPL-3.0-or-later (checked 2027-01-01 by
reading the field of every file). The CC-BY-4.0 text is patches/Factory Presets/LICENSE, installed.

## Licences

- Helm and mopo: GPL-3.0-or-later (COPYING; file headers "version 3 ... or any later version").
- JUCE 5.0: juce_core, juce_audio_basics, juce_audio_devices, juce_events: ISC; the other modules: GPL-3.0 (JUCE 5's
  open-source option; "GPL v3", recorded as GPL-3.0-only). JUCE/README.md (installed) states this. Bundled in JUCE
  and compiled in: FLAC and libvorbis/libogg (BSD-3-Clause), libpng (Libpng), libjpeg (IJG), zlib (Zlib).
- DISTRHO's JUCE LV2 wrapper (juce_LV2_Wrapper.cpp) has no licence header; it comes from DISTRHO's JUCE fork and is
  covered by the program's GPL here. The LV2 headers it bundles are ISC.
- concurrentqueue: BSD-2-Clause; its blocking queue's semaphore: Zlib.
- Fonts compiled into the program (fonts/: Roboto, Droid Sans Mono): Apache-2.0.
- Factory patches: CC-BY-4.0 and GPL-3.0-or-later (above).

## History (newest first)

- 0.9.0 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
