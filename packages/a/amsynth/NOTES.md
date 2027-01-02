# amsynth

amsynth (Nick Dowell and contributors): an analogue-modelling (virtual analogue) subtractive synthesizer: two
oscillators with sync, a 12/24 dB resonant filter, two envelopes, an LFO, distortion and reverb, mono/poly/legato
modes, microtuning (Scala files, MTS-ESP), and hundreds of presets in banks. Built here: the standalone program
`amsynth` (JUCE GUI), the LV2 plugin with its UI, the VST2 plugin, the DSSI plugin with its GUI, the factory banks
and skin, translations, the man pages (English, German, French), icons, desktop entry and AppStream data.

## Source

Release 2.0.1 (2026-11-21), the latest (tag `release-2.0.1`); the release tarball from GitHub (configure generated).
Since 2.0 the GUI is JUCE: external/JUCE holds the modules amsynth uses (juce_core, data_structures, events,
graphics, gui_basics; JUCE 7.0.2), compiled into the programs by its Makefile.am. Also bundled: freeverb (public
domain), the MTS-ESP client (0BSD), the VeSTige header (from Ardour, GPL-2.0-or-later), NSM's nsm.h.

## Source changes (setup, each with a check)

JUCE 7.0.2 on musl, the same three changes as the libopenshot-audio, tal-noisemaker and odin2 recipes (JUCE 8 does
them itself): `<execinfo.h>`/backtrace() only where it exists (the crash stack trace says "no stack trace on this
system"); `stat` instead of glibc's `stat64`; the user's language from `$LANG` instead of glibc's
`_NL_IDENTIFICATION_*` nl_langinfo keys. JUCE's files have CRLF line ends; the perl patterns allow the \r.

## Decisions

- Everything configure offers is on: GUI, ALSA, JACK (PipeWire's libjack), OSS (musl has sys/soundcard.h), NSM,
  MTS-ESP, DSSI with its GUI (liblo), LV2, VST2 (through VeSTige, no Steinberg SDK), man pages (pandoc). LASH is not:
  dead upstream, not packaged.
- JUCE's bundled libjpeg code is compiled in (upstream's `JUCE_INCLUDE_JPEGLIB_CODE=1`); libpng and zlib are the
  system's. JUCE 7 opens the X11 libraries with dlopen: they are rundeps (the brief's list for JUCE 6+ GUIs).
- No CPU flags upstream (no -march, -msse); our CFLAGS decide.
- `make check` runs amsynth-tests (the synth core).
- Upstream installs its AppStream data in /usr/share/appdata (amsynth.appdata.xml and three add-ons for its own
  plugins that extend amsynth.desktop), which dkbuild's catalog does not read; left as they are. The add-on offered
  with the hosts is ours (below).

## Default audio

The standalone program's audio driver is "auto": JACK first (under PipeWire that is pipewire-libs' libjack.so.0; it
never starts jackd), then ALSA ("default", i.e. PipeWire), then OSS. With JACK it auto-connects by default
(`jack_autoconnect true`, also `--jack_autoconnect`): its two outputs to the first two physical audio playback ports
(`jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical | JackPortIsInput)`), which PipeWire's libjack
lists with the default sink first (cf. guitarix/NOTES.md), and its MIDI input from every physical MIDI source. So
it plays on the desktop's default output out of the box; no change needed. On a mono device only the left output is
connected (the second jack_connect gets no port and fails quietly). Not tested on a running system.

The plugins' audio is routed by their host.

## Desktop entry (data/amsynth.desktop.in, upstream)

Name=amsynth, GenericName=Analog Modelling SYNTHesizer, Categories=AudioVideo;Audio;X-Synthesis;, Icon=amsynth
(hicolor 48 px and scalable), X-NSM-Capable=true. Keywords upstream: music;synthesiser;softsynth;midi;jack;realtime;
standalone; the install step appends synthesizer;synth;instrument;analog;keyboard;.

## AppStream add-on (files/org.fenriros.plugins.amsynth.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla instruments), `org.zrythm.Zrythm` (Gjallar loads LV2) and
`org.rncbc.qtractor` (LV2, DSSI). Not Audacity: an instrument.

## Checked

In a scratch copy on the host, against a sysroot made of the repository's -devel packages: configure, and the whole
tree compiles with clang/libc++/musl after the setup's JUCE edits (the links failed there only because libtool
followed the sysroot's .la paths); the seds pass shellcheck -s dash. Not checked: linking, the DSSI plugin (dssi.h was
not in the sysroot), `make check`, the man pages (no pandoc on the host), anything at run time.

## Licences

- amsynth: GPL-2.0-or-later (COPYING).
- JUCE 7 modules: juce_core and juce_events ISC; juce_data_structures, juce_graphics and juce_gui_basics GPL-3.0
  (JUCE's open-source option; external/JUCE/LICENSE.md). The combined programs and plugins are therefore distributed
  under GPL-3.0.
- MTS-ESP client: 0BSD (external/MTS-ESP/LICENSE). JUCE's bundled libjpeg: IJG. freeverb: public domain. VeSTige:
  GPL-2.0-or-later.

## History (newest first)

- 2.0.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
