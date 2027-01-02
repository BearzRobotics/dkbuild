# yoshimi

Yoshimi (Will Godfrey and others): a fork of ZynAddSubFX 2.4 (2009) with the same three engines (ADDsynth, SUBsynth,
PADsynth), effects, microtonal tunings, vector control, MIDI learn, a command-line interface and the instrument
banks. Built here: the standalone program `yoshimi` (FLTK editor and CLI), the LV2 plugin (single and 16-part
"Yoshimi-Multi", with the FLTK editor as its external UI), the banks, presets and example files, the
documentation (/usr/share/doc/yoshimi), the man page, icons, desktop entry and AppStream metainfo.

## Source

Release 2.3.6.6 (2026-11-23), the latest; the GitHub tag archive (no submodules).

## Decisions

- No source changes. Mini-XML 4 is found first (`pkg_search_module(MXML mxml4 mxml>=2.5)`), FLTK 1.4 is supported
  upstream: with FLTK's Cairo support (packages/f/fltk builds FLTK_OPTION_CAIRO_WINDOW/EXT) Yoshimi draws through
  `Fl::cairo_make_current()` and works under Wayland and X11 (src/Misc/Config.h); without it, it would force X11.
- musl has no argp: upstream's CMake checks libc and then looks for libargp (argp-standalone, static).
- CPU flags: upstream's defaults are `-ffast-math -fomit-frame-pointer` and `-O3`; BuildForThisCPU (`-march=native`)
  and the -march options are off by default and stay off.
- `LV2_INSTALL_DIR=lib/lv2` is passed: upstream would install to `$LV2_PATH` instead when that directory exists.
- Check: there is no test suite, but Yoshimi has a test invoker for regression tests (dev_notes/
  Automated_Testing_Support.txt): the CLI command `set test target FILE` then `execute` renders four notes of the
  default instrument offline and exits. The check step does that with the null backend and checks the raw file is not
  silence; test.toml does the same on the installed program.

## Default audio

The standalone program's defaults (src/globals.h, Config.cpp): JACK audio (under PipeWire that is pipewire-libs'
libjack.so.0; `startJack` is off, so it never starts jackd), ALSA MIDI, `connect_jack_audio` on, ALSA devices
"default". With JACK it connects its main left/right outputs to the first two physical playback ports, which
PipeWire's libjack lists with the default sink first (cf. guitarix/NOTES.md); its MIDI input is not connected (ALSA
sequencer; the user connects a keyboard). If JACK cannot start or the connection fails, the instance manager tries
the next scenario: JACK with JACK MIDI, then ALSA audio and MIDI ("default", i.e. PipeWire's ALSA plugin), then
without MIDI. So it plays on the desktop's default output out of the box; no change needed. (It asks
jack_get_ports() for any type, not only audio, and for a second port on a mono device; either failure makes it fall
back to ALSA "default", which still plays.) Not tested on a running system.

The plugin's audio is routed by its host.

## Desktop entry (desktop/yoshimi.desktop.in, upstream)

Name=Yoshimi, GenericName=Synthesizer, Icon=yoshimi (hicolor 64/128/256 px and scalable),
Categories=Music;Midi;AudioVideo;X-Sound;Audio;X-Multitrack;X-Alsa;X-Jack;. Keywords upstream:
music;synthesiser;softsynth;microtonal;multichannel;midi;alsa;jack;realtime;standalone;lv2; the install step appends
synthesizer;synth;instrument;keyboard;. Upstream's metainfo (net.sourceforge.projects.yoshimi_2247, an app) is
installed in /usr/share/metainfo.

## AppStream add-on (files/org.fenriros.plugins.Yoshimi.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla instruments), `org.zrythm.Zrythm` (Gjallar loads LV2) and
`org.rncbc.qtractor`. Not Audacity: an instrument.

## Checked

In a scratch copy on the host, against a sysroot made of the repository's -devel packages and Mini-XML 4.0.7 built
there: the headless build (BuildWithFLTK=OFF, LV2Plugin=OFF) configures, compiles and links with clang/libc++/musl and
argp-standalone, and the test invoker renders sound (192512 frames, not silence). The FLTK editor: FLUID 1.4.5 (built
in scratch) converts all 21 .fl files, and the generated code, the UI sources and the LV2 plugin pass `clang++
-fsyntax-only -march=x86-64` against FLTK 1.4.5's headers, with and without FLTK's Cairo support. Not checked: CMake
finding the installed FLTK, the GUI/LV2 link, anything with sound at run time.

## Licences

GPL-2.0-or-later (COPYING; its foreword confirms "version 2, or any later version"). The banks come from ZynAddSubFX
and its users, under the same terms.

## History (newest first)

- 2.3.6.6 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
