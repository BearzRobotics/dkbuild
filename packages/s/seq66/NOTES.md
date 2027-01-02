# seq66

Seq66 (Chris Ahlstrom): a live MIDI looper and sequencer, the continuation of Seq24 and Sequencer64. A grid of
pattern slots to launch live (with Launchpad/APC grid-controller maps), pattern and song editors, mute groups,
playlists, MIDI learn, an LFO and a pattern fixer, NSM session support. `qseq66` is the Qt program, `seq66cli` the
headless one (it can run as a daemon driven by a MIDI controller). MIDI only: it does not play audio.

Source: release 0.99.28 (2026-10-09), the latest; the tag archive (the release's assets are Windows builds).
Licence: the program's sources carry GPL-2.0-or-later headers (data/license.text says GPLv3 for applications and
LGPL for the libraries, but every source file says version 2 or later, and the libraries are static and internal);
the user manual and the other installed documents are GFDL-1.3-or-later. LICENSE.GPL, LICENSE.LGPL, LICENSE.FDL and
license.text are installed.

## Decisions

- **lib66**: 0.99.28 builds with meson, whose meson.build takes ahlstromcj's lib66 as a git subproject
  (subprojects/liblib66.wrap, `revision = head`: no release, no tag, no licence stated) and links it to every
  target. No Seq66 source includes a lib66 header (the setup step checks every include against lib66's header
  names), so it is replaced by an empty `declare_dependency()`; the build needs no download. If a later release
  starts using lib66, the check fails and lib66 has to be packaged. potext (the other wrap) is only for
  `-Dpotext`, off.
- Upstream's defaults, named: ALSA and JACK MIDI through its RtMidi-derived engine, JACK transport, NSM (liblo), GUI
  and CLI. JACK session off (deprecated by JACK, not in PipeWire). PortMidi off (upstream's engine for Windows and
  macOS).
- libc++ and musl: five files use a header libstdc++ brings in through others (`<cstdlib>` three times,
  `<algorithm>`, `<new>`), added one each; recmutex.cpp's static recursive mutex uses glibc's
  PTHREAD_RECURSIVE_MUTEX_INITIALIZER_NP, spelled for musl when it is missing (musl keeps the mutex type in the first
  int; PTHREAD_MUTEX_RECURSIVE there is what pthread_mutex_init() sets for a recursive attribute).
- Installed by hand what the meson install misses: the icons into /usr/share/icons/hicolor (meson puts them under
  /usr/share/seq66-0.99, where the icon theme does not look), the AppStream file (id seq66.desktop, matching the
  desktop file) and the three man pages. The data (sample configurations, palettes, controller maps, drum and patch
  files) stays in /usr/share/seq66-0.99 as upstream installs it; the user manual PDF and the tutorial in
  /usr/share/doc/seq66-0.99.
- Search words added to the desktop entry.
- Checked: every non-Qt source (libseq66, libsessions, seq_rtmidi, seq66cli; 107 files) passes
  `clang++ -std=c++17 -fsyntax-only -march=x86-64` against musl, libc++, alsa-lib, liblo and PipeWire's JACK
  headers with the fixes above (and failed in the six places named without them), and so do the 50 Qt sources
  (seq_qt5, qseq66) against Qt 6 with the forms made by uic. The setup step's seds were run on a copy of the
  source. Nothing was built.

## Network

Seq66 listens only as an NSM client: when it runs in an NSM session (NSM_URL set by nsmd, RaySession), it opens a
liblo OSC server, which listens on every interface and accepts /nsm/client/open and /nsm/client/save (open or save
files) from anyone. patches/local-osc.patch adds new-session-manager's FenrirOS header
(libsessions/src/nsm/fenriros_local_osc.h, the same code) and includes it in nsmbase.cpp, the only file that
registers OSC methods (the setup step checks): messages from other machines are dropped unless
`NSM_OSC_ALLOW_REMOTE=1`, the variable new-session-manager uses, which nsmd's children inherit. Outside a session
nothing listens. seq66cli runs only when started; no service is installed.

## Default audio

Seq66 makes no sound: it sends MIDI. By default (upstream's first-run configuration) it uses JACK MIDI (PipeWire)
and connects its MIDI ports to the MIDI ports it finds (a keyboard in, a running synth out), by port lists, not by
system:* names. To hear it, start a synth (FluidSynth, Qsynth, a plugin host); ALSA MIDI with `--alsa`. Not tested
on a running system.

## History (newest first)

- 0.99.28 r1 (2027-01-01, the user: every plugin for the audio apps): written; NSM OSC from this machine only. Not
  built.
