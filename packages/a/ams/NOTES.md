# ams

AlsaModularSynth (Matthias Nagorni, then Karsten Wiese, Guido Scholz and others): a realtime modular synthesizer and
effect processor: VCOs, VCFs, envelopes, LFOs, sequencers, scopes, spectrum, LADSPA plugins as modules, patched
with cables on screen; MIDI control of every parameter; polyphony. Qt 5 interface. Built here: `ams`, its
translations (de, fr), demo patches, instruments, tutorial, colour schemes, the man page, an icon and a desktop
entry.

## Source

Release 2.2.1, the latest; from SourceForge (configure generated with autoconf 2.71, used as it is).

## Source changes

- patches/jack-autoconnect.patch (src/synthdata.cpp): ams registers its JACK outputs (out_0, out_1, ...) but connects
  none, so it is silent until the user patches it in a graph tool. After `jack_activate()` it now connects out_0 and
  out_1 to the first two ports from `jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE, JackPortIsPhysical |
  JackPortIsInput)` (the first one twice on a mono device), except when a JACK session restores the connections.
  As in the geonkick and minicomputer recipes; no `system:*` names.
- setup, src/main.h: the ALSA fallback's default device `plughw:0,0` (the first card) becomes `default`.

## Decisions

- Qt 5 (upstream's default; Qt 4 is not packaged). The ALSA driver is zita-alsa-pcmi (configure prefers it to
  clalsadrv, which is not packaged); the setup checks configure found it. JACK with session support; LADSPA modules
  searched in /usr/lib/ladspa (`--with-ladspa-path`, also $LADSPA_PATH at run time).
- configure adds `-m64 -msse -mfpmath=sse -ffast-math` on x86_64 (all within the x86-64 baseline).
- Debian's only patch adds a wrapper that sets LADSPA_PATH and passes --jack when jackd runs: not needed (ams tries
  JACK first, PipeWire's libjack answers).
- Desktop entry (files/ams.desktop, ours: upstream has none) with upstream's 32 px XPM icon
  (/usr/share/pixmaps/ams_32.xpm), and Keywords.

## Default audio

ams tries JACK first (PipeWire's libjack here; it never starts jackd) and now connects its first two outputs to
the physical playback ports (patch above), the "PCM Out" module's ports. If JACK fails it opens ALSA, now on the
"default" device. MIDI: an ALSA sequencer port ("default"), connected by the user. Not tested on a running system.

## Checked

Every C++ file in src/ passes `clang++ -fsyntax-only -march=x86-64 -fPIC` (clang 23, libc++) against the
repository's qt5-qtbase, alsa-lib, pipewire (JACK), fftw and ladspa-sdk headers and zita-alsa-pcmi 0.6.1's header;
the only errors came from -D flags that src/Makefile.am passes (paths, PACKAGE_STRING) and the hand-written
config.h lacked. synthdata.cpp with the patch compiles too. Not checked: configure, moc/lrelease, linking, anything at
run time.

## Licences

GPL-2.0-only (COPYING; the source headers say "GNU General Public License version 2", no "or later"); src/nsm.h
(Jonathan Moore Liles' NSM client header) ISC (Debian's copyright file).

## History (newest first)

- 2.2.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
