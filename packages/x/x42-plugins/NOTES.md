# x42-plugins

Robin Gareus's LV2 plugin collection as the combined release tarball he publishes (gareus.org/misc/x42-plugins,
dated versions; the 24 plugin repositories and robtk, his UI toolkit, in one tree with their versions in
plugin.versions). 20260908 is the newest (the directory listing is closed; Repology and Alpine's 20260420 were used
to find it). Plain Makefiles per bundle, installed to /usr/lib/lv2/<name>.lv2, plus standalone JACK programs in
/usr/bin (x42-fil4, x42-tuna, x42-meter, x42-scope, x42-fat1, x42-dpl, x42-darc, x42-mixtri, x42-spectr,
x42-stepseq, x42-phaserotate, x42-matrixmixer) and their man pages.

The bundles: balance (stereo balance/width), controlfilter, darc (compressor), dpl (digital peak limiter),
fat1 (autotune / pitch correction), fil4 (parametric equalizer), matrixmixer, meters (VU, PPM, EBU R128 loudness,
K-meters, goniometer, phase, spectrum, ...), mididebug, midifilter (MIDI filters), midigen, midimap, mixtri
(trigger/mixer with an LTC generator: libltc), nodelay, onsettrigger, phaserotate, sisco (oscilloscope), spectra
(spectrum analyser), stepseq (step sequencer), stereoroute, testsignal, tuna (tuner), xfade, zconvo (convolution).

## Licences

Each bundle's COPYING is GPL-2 (darc and dpl: GPL-3), and the sources say "version 2, or (at your option) any later
version". Files taken from Fons Adriaensen's zita code (the zita-resampler copies in meters and sisco, fat1's
resampler, dpl's peak limiter, zconvo's zeta-convolver) are GPL-3.0-or-later, which makes those bundles GPL-3. robtk's
pugl (also balance.lv2/pugl) is ISC (David Robillard), robtk/sofd (file dialog) MIT. Hence
`GPL-2.0-or-later AND GPL-3.0-or-later AND ISC AND MIT`. Every bundle's COPYING is installed under its name.

## Build choices

- CPU flags: every Makefile sets `OPTIMIZATIONS ?= -msse -msse2 -mfpmath=sse -ffast-math -O3 ...` on x86. Given on
  the make command line, OPTIMIZATIONS replaces that with only the math flags and -DNDEBUG, and our CFLAGS/CXXFLAGS
  (environment; the Makefiles use `CFLAGS ?=` or `override CFLAGS += $(OPTIMIZATIONS)`) give -O and -march. SSE2 is
  in the x86-64 baseline anyway; nothing in the default targets uses AVX. phaserotate.lv2/cli adds -mavx, but it is
  not built by the top Makefile.
- No upstream source is changed.
- balance.lv2's UI renders text with FTGL from a TTF file opened at run time (FONTFILE, upstream default
  FreeSansBold.ttf; only the OTF is packaged here): DejaVu Sans Bold, a rundep. Without an existing FONTFILE at build
  time the UI is silently left out, so the install step checks for balanceUI.so.
- sisco.lv2 can also build a GTK2 UI (BUILDGTK, default no); left at upstream's default: the OpenGL UI is the same
  scope, and the GTK2 one is only for hosts that cannot show an X11 UI.
- Default audio devices (2027-01-01, the user: apps use the system's default input and output): the JACK programs make
  no connections by default (robtk/jackwrap.c, JACK_AUTOCONNECT 0: bit 1 audio in, 2 audio out, 4 MIDI in, 8 MIDI
  out). Built with `-DJACK_AUTOCONNECT=2` they connect their audio outputs to the first physical playback ports, and
  with `-C` they do not. PipeWire's libjack (1.6.12,
  pipewire-jack.c port_compare_func) sorts jack_get_ports so the default source's and the default sink's ports come
  first, so that is the device the desktop's sound settings chose. MIDI ports are not auto-connected.
  Outputs only (the user, 2027-01-01): with 3 (in and out) the programs with both (x42-fil4, x42-fat1, x42-darc, ...)
  passed the microphone to the speakers, which howls with a live microphone and speakers. So the input is connected
  by hand (qpwgraph, or Carla's patchbay), also for the input-only ones (x42-tuna, the meters, the scope).
- UIs: the LV2 UIs are X11 OpenGL windows (pugl), shown by the host (Ardour, through suil); on a Wayland desktop they
  need XWayland. The plugins' DSP needs no display. Bundles without a custom UI (controlfilter, mididebug, midifilter,
  midigen, midimap, nodelay, onsettrigger, stereoroute, testsignal, xfade, zconvo) use the host's generic controls.
- An AppStream add-on (files/org.fenriros.lv2.x42.metainfo.xml) extends `ardour9` (Ardour 9 installs
  ardour9.desktop: gtk2_ardour/wscript names it after lwrcase_dirname) and `org.audacityteam.Audacity` (loads LV2).

## History (newest first)

- 20260908 r1 (2027-01-01, the user: Ardour plugins): written, with libltc and ftgl. Not built.
