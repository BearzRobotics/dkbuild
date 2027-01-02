# dpf-plugins

DISTRHO's collection of plugins built with DPF (the DISTRHO Plugin Framework), each as LV2 (/usr/lib/lv2), VST2
(/usr/lib/vst), VST3 (/usr/lib/vst3) and CLAP (/usr/lib/clap), most also as LADSPA and DSSI (/usr/lib/ladspa,
/usr/lib/dssi, DSP only and with a UI) and as a standalone JACK program in /usr/bin:

- Mini-Series: 3BandEQ (three-band equaliser), 3BandSplitter (crossover to three stereo outputs), PingPongPan;
- ndc Plugs: AmplitudeImposer, CycleShifter, SoulForce (shaping/distortion);
- MVerb (Martin Eastwood's reverb), Nekobi (a TB-303 style bass synth, from nekobee), Kars (Karplus-Strong plucked
  string synth);
- Max-Gen examples: MaBitcrush, MaFreeverb, MaGigaverb, MaPitchshift;
- glBars (OpenGL bars visualizer, with a JACK program) and ProM (the projectM/Milkdrop music visualizer; LV2, VST2,
  VST3 and CLAP, no JACK program or LADSPA upstream).

For the user's request (2027-01-01): every plugin for the audio apps.

## Source

v1.7 (2023-04-15) is the newest tag and release (the default branch has later commits, no later tag); its GitHub
release has binaries only, so the tag's archive is used. DPF-Plugins keeps DPF, pugl and ProM's projectM copy in the
repository itself (its README: "This repository does not use submodules"), so the tag archive is the whole source.

## Licences

Per plugin (the top LICENSE file lists them; each plugin directory has its licence file, all installed): Kars and the
Max-Gen plugins ISC (Max-Gen's gen~ exports MIT, Cycling '74), AmplitudeImposer, CycleShifter and SoulForce MIT,
3BandEQ, 3BandSplitter, PingPongPan and ProM LGPL-3.0 (the licence text without an "or later"; recorded as
LGPL-3.0-only), MVerb GPL-3.0-or-later, Nekobi GPL-2.0-or-later, glBars GPL-2.0-or-later in its source headers (the
LICENSE file beside it is GPL-3.0's text). ProM's bundled projectM 3 is LGPL-2.1 (projectM/LICENSE.txt); its fonts are
Bitstream Vera. The projectM presets carry no licence of their own: they come as upstream ships them in projectM's
own release (unverified beyond that; a question for the maintainer if it matters). DPF and pugl ISC; from DPF: the VST2
headers BSD-3-Clause, nanovg Zlib, DejaVu Sans Bitstream-Vera, RtAudio/RtMidi MIT.

## Build choices

- `make PREFIX=/usr NOOPT=true CLANG=true SKIP_STRIPPING=true`, as packages/z/zam-plugins: NOOPT drops DPF's
  -mtune/-msse flags (our CFLAGS decide, plain -march=x86-64), CLANG skips its compiler probe. No upstream source file
  is changed apart from the JACK patch below. This DPF (2023) has no Audio Unit target, so there is no BUILD_AU.
- ProM: the system's projectm is 4.x (`projectM-4`, a C API); ProM is written against projectM 3's C++ API and looks
  for `libprojectM` (3.x) with pkg-config, so it builds the copy in plugins/ProM/projectM, as upstream's releases do.
  Its FileScanner uses fts(3) (HAVE_FTS_H=1 from ProM's Makefile): musl has no fts, so musl-fts-devel and
  `LDFLAGS=-lfts` (as packages/c/carla). ProM's Makefile also sets `-fopenmp` in CUSTOM_BUILD_FLAGS, which DPF's
  Makefiles never read: no OpenMP is used, none is needed.
- ProM's presets and fonts (about 30 MB) are copied into each of its four bundles by `make install` (`cp -rL` of the
  links the Makefile made); `install` replaces the VST2, VST3 and CLAP copies with relative links to the LV2
  bundle's, so the package carries them once. The plugin reads them through the links as from a directory.
- Builddeps for DPF's optional parts, as zam-plugins: cairo (libdgl-cairo, built by `make -C dpf/dgl`), liblo
  (DSSI UIs), Xcursor/Xext/Xrandr (pugl), ALSA, libpulse-simple and SDL2 for the JACK programs' fallback when no
  JACK server answers. dpf/utils/generate-ttl.sh is bash: bash is a hostdep.
  No dbus: DPF uses it only for its file browser, which none of these UIs opens (libdgl is built with
  FILE_BROWSER_DISABLED=true).
- Checked on the host (2027-01-02, `clang++ -fsyntax-only -march=x86-64`, musl and libc++, headers from the repo's
  -devel packages): every plugin's sources, DPF's plugin and UI mains for each format, libdgl and ProM's 62 projectM
  files: no errors. Not built.

## Default audio

DPF's standalone JACK programs connect no ports. files/dpf-jack-autoconnect.patch (the patch of
packages/s/stomptuner, fitted to this DPF copy; applied in `setup`) adds, after `jackbridge_activate`, an optional
connection to the first physical ports found with `jack_get_ports(..., JackPortIsPhysical | ...)`, never by jackd's
`system:playback_N` names (cf. packages/g/geonkick/NOTES.md). It is compiled only with `FENRIROS_JACK_AUTOCONNECT`
defined: bit 1 connects the audio inputs to the first capture ports, bit 2 the audio outputs to the first playback
ports (a mono output, as Kars's and Nekobi's, to the first two). Built with 2: the outputs go to the default output
device (PipeWire's libjack lists the default sink's ports first); the inputs stay unconnected, since an effect fed
from the microphone and played to the speakers howls. So Kars and Nekobi sound as soon as a MIDI keyboard is
connected to them; the effects and glBars still need an input connected in a patchbay (qpwgraph). Not tested on a
running system. Inside a host (Ardour, Carla) the host routes the plugins.

## UIs

The UIs are X11 OpenGL windows (pugl); on a Wayland desktop they need XWayland. The LADSPA versions have no UI.

## Add-on

files/org.fenriros.plugins.DPFPlugins.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms,
org.audacityteam.Audacity, org.audacityteam.Audacity3 and org.zrythm.Zrythm (the effects in Audacity; the synths in
the others).

## History (newest first)

- 1.7 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
