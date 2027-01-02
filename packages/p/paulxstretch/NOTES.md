# paulxstretch

PaulXStretch (Jesse Chappell / Sonosaurus, after Xenakios' PaulXStretch and Nasca Octavian Paul's Paulstretch):
extreme time stretching. It slows a recording down by anything up to thousands of times and keeps the pitch, turning a
sung phrase or a chord into an ambient texture or drone. It also has pitch shift, frequency shift, spread,
harmonics, a spectral filter, "freeze", binaural beats, recording of live input and offline rendering. JUCE 6.1.2,
CMake, FFTW. Built here: the standalone program (/usr/bin/paulxstretch), VST3 (/usr/lib/vst3/PaulXStretch.vst3) and
CLAP (/usr/lib/clap/PaulXStretch.clap).

## Source

Tag v1.6.0 (2022-06-16, the latest release; upstream has made none since, so it is unmaintained). The tag archive
carries JUCE 6.1.2 (upstream's fork) and clap-juce-extensions with clap and clap-helpers in deps/ (git-subrepo, not
submodules). Nothing is downloaded at build time. deps/mac and deps/windows hold prebuilt FFTW libraries for those
platforms; setup removes them so nothing can link them.

## Build choices

- FFTW: the system's libfftw3f (fftw-devel), as upstream's Linux build. Source/PS_Source/Stretch.h included a copy of
  FFTW's public header from its own directory; it now includes the system's <fftw3.h> (sed + grep) and the copy is
  removed, so the header matches the library.
- Formats: upstream's Linux list, VST3, CLAP and Standalone. No LV2 (upstream does not offer it), no VST2/AAX (they
  need SDKs that are not free). Upstream's linux/install.sh copies the CLAP into the user's ~/.clap; the package
  installs it in /usr/lib/clap.
- JUCE_JACK=1 (upstream): <jack/jack.h> from pipewire-devel; JUCE opens libjack.so.0 (PipeWire's, pipewire-libs)
  at run time.
- LTO: upstream links `juce_recommended_lto_flags` (-flto in Release). Left as upstream; if the link fails, drop it
  with a sed (cf. dexed's NOTES.md).
- CPU: `-march=native` only on ARM (upstream's CMake); on x86-64 nothing. pffft.c (compiled, unused with FFTW) uses
  SSE1 intrinsics, which are in the x86-64 baseline. Plain -march=x86-64.
- Run-time X11 libraries as rundeps (libx11, libxext, libxcursor, libxinerama, libxrender, libxrandr): JUCE opens them
  with dlopen, which the library scan does not see.

## Source changes (musl / libc++), seds in setup with a test after each

JUCE 6.1.2, the same changes as the tal-noisemaker and vaporizer2 recipes make (files with CRLF ends):
- `<execinfo.h>`: included only where it exists; getStackBacktrace() says "no stack trace on this system".
- `struct stat64` only with glibc (musl's stat is 64-bit).
- getUserLanguage()/getUserRegion(): JUCE's BSD branch without glibc (no `_NL_IDENTIFICATION_*` in musl).
- AudioPluginInstance's unused `short[][2]` template constructor removed (clang 19+ rejects it).
- `-include type_traits` in CXXFLAGS, as for JUCE 7 (vaporizer2).

Checked on the host (musl, clang, libc++, -march=x86-64, C++17, after the seds, with a hand-written stand-in for the
generated JuceHeader.h): the DSP (Source/PS_Source/*.cpp, WDL resample, ps3_BufferingAudioSource), PluginProcessor's
own code, CustomLookAndFeel, GenericItemChooser and SonoChoiceButton pass `clang++ -fsyntax-only`; the errors left
came from the stand-in header (BubbleMessageComponent, the JucePlugin_* codes JUCE's CMake defines), none from musl
or libc++. JUCE's GUI modules could not be checked (no X11 or freetype headers on the host).

## Default audio (standalone)

Upstream's own standalone window (Source/CustomStandaloneFilterWindow.h, JUCE's with changes) initialises JUCE's
AudioDeviceManager with no preferred device, so the first device type is used: JUCE 6.1.2 lists ALSA before JACK
(juce_AudioDeviceManager.cpp), and its ALSA type lists "default" first, which is PipeWire. PaulXStretch plays to the
desktop's default output and records from the default input (for live input capture) with no change. JACK
(PipeWire's libjack) is the other choice in the settings.

## Desktop entry

Upstream's linux/paulxstretch.desktop is installed as it is, except its Keywords line: upstream's
`live;online;music;conference;` was copied from SonoBus (the same developer's network-jamming program) and describes
that program. It is replaced (sed + grep) with stretch, time stretch, timestretch, slow down, paulstretch, ambient,
drone, sound design, freeze, audio, music, voice, vocals, singing. Icons: images/paulxstretch_icon_{1024,256}_rounded.png
in hicolor. Upstream's entry registers `x-scheme-handler/paulxstretch` (from the iOS build); kept as upstream.

## AppStream add-on (files/org.fenriros.plugins.PaulXStretch.metainfo.xml)

Extends `ardour9`, `carla`, `lmms`, `org.zrythm.Zrythm` (Gjallar), `org.audacityteam.Audacity` and
`org.audacityteam.Audacity3` (both Audacity versions load VST3 effects).

## Licences (maintainer: please look)

- PaulXStretch: GPL-3.0 with a section 7 additional permission (app stores, AAX); file headers say
  "GPLv3-or-later WITH Appstore-exception". README and LICENSE say Paul Nasca, Xenakios and Jesse Chappell all agreed
  to it. But Source/PS_Source/*.cpp (Paul Nasca's Paulstretch code) still carry his original header, "version 2 of the
  GNU General Public License" (GPL-2.0-only), which on its face cannot combine with GPL-3.0 JUCE; upstream's statement
  that he permitted the relicensing is the only basis. The licence field lists GPL-2.0-only for those files as they
  are marked.
- JUCE 6.1.2: GPL-3.0 (its open-source option); its VST3 SDK: GPL-3.0 (its open-source option); code JUCE compiles
  in: zlib (Zlib), libpng (Libpng), libjpeg (IJG), FLAC and Ogg Vorbis (BSD-3-Clause).
- WDL resampler (Cockos): Zlib. pffft: FFTPACK's BSD-like licence (LicenseRef-FFTPACK).
- clap, clap-helpers, clap-juce-extensions: MIT.
- Licence files are in /usr/share/licenses/paulxstretch/.

## History (newest first)

- 1.6.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
