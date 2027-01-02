# drumgizmo

DrumGizmo: a sampler for acoustic drum kits recorded with many microphones (one output channel per microphone, up
to 16), with humanizing, bleed control and velocity layers. Shipped as the LV2 instrument
`/usr/lib/lv2/drumgizmo.lv2` (URI http://drumgizmo.org/lv2) with its own X11 GUI, and the command-line programs
`drumgizmo` and `dgvalidator` (checks a kit's XML). The kits are separate downloads: packages `drumgizmo-kit-*`.

Version: 0.9.20 (2022-09-08) is the newest release (https://www.drumgizmo.org/releases/ and its atom.php feed, read
2027-01-01; only DGEdit 0.10.0 came later). The tarball is upstream's `make dist` archive (configure included; its
config.sub is from 2016 and knows musl, so no autoreconf).

## Licence

LGPL-3.0-or-later (COPYING, and most sources: src/, dggui/, plugingui/, plugin/, drumgizmo/). Bundled and linked
into the plugin and programs, with other licences:

- zita-resampler 1.6-era copy (zita-resampler/libs, Fons Adriaensen): GPL-3.0-or-later. Compiled into libdg from
  source, so it is not swapped for our zita-resampler package (it is not a linked library here; the plugin and
  programs together are therefore effectively GPL-3.0-or-later).
- dggui/utf8.cc: GPL-3.0-or-later. hugin/ (logging): GPL-2.0-or-later.
- pugixml 1.9: MIT. lodepng (dggui/lodepng): Zlib. plugin/plugingizmo/inline-display.h and plugin/manifest.ttl: ISC.

## Build choices

- `--enable-lv2 --enable-cli --enable-gui=x11 --with-nls`: the plugin, its GUI and the programs with all their Linux
  engines: input `midifile` (needs libsmf, written for it: packages/l/libsmf), `jackmidi`, `alsamidi`, `test`,
  `dummy`; output `jackaudio`, `alsa`, `wavfile`, `dummy`.
- Not built: the VST plugin (needs Steinberg's proprietary VST 2.4 SDK) and OSS (upstream enables it only on
  FreeBSD; musl has no `<sys/soundcard.h>`).
- `--enable-sse=2` on x86_64 (only `-msse -msse2`, the x86-64 baseline; the default `auto` reads the build machine's
  /proc/cpuinfo and adds `-msse3`), `--disable-sse` elsewhere. No source tests the `-DSSE` it also defines.
- Tests: `--with-test`, and `make check` runs every unit test but `lv2`: that one loads the plugin from the
  *installed* /usr/lib/lv2 (LV2_PATH compiled in from --with-lv2dir), which is empty at check time. The list is
  given as `TESTS=` on the make command lines (`$DG_TESTS` in `environment`), which also keeps the lv2 test from
  being built (it would need lilv, serd and OpenSSL). Some tests are timing-based (semaphoretest,
  audiocacheeventhandler): if one fails on a loaded build machine, look there first.
- No libraries are installed (libdg, libdggui, libplugingui are libtool convenience libraries), so no `-static`.
- The French man pages (installed as `man1/*.fr.1` by upstream's man_MANS) are moved to `man/fr/man1`.

## FenrirOS default

- The GUI's kit file browser starts in `/usr/share/drumgizmo/kits` (the package makes the directory; the kit packages
  install there) instead of the host's working directory: `setup` changes the default of `defaultKitPath` in
  plugingui/pluginconfig.cc. A path the user browses to is saved in `~/.drumgizmo/plugingui.conf` and wins, as
  upstream. Upstream has no system kit directory of its own.
- Audio: nothing to set. The plugin takes its audio and MIDI from the host. The `drumgizmo` program needs `-i` and
  `-o` on every run (no default engine); `-o alsa` plays to ALSA `default` (PipeWire here), `-o jackaudio` makes
  PipeWire JACK ports without connecting them. Offline rendering, useful for tests:
  `drumgizmo -i midifile -I file=song.mid,midimap=.../Midimap.xml -o wavfile -O file=out kit.xml` writes one WAV per
  channel.
- No desktop entry (upstream has none; the program is a command-line tool). An AppStream add-on
  (files/org.fenriros.lv2.DrumGizmo.metainfo.xml) offers the plugin on the pages of `ardour9`, `carla`, `lmms` (LV2
  through its Carla instruments) and `org.zrythm.Zrythm` (Gjallar).

## Not checked

- Nothing built. The sources were syntax-checked with the host's clang++ and libc++ (`-std=c++11`, as configure
  sets) where their headers were available (everything but the X11, sndfile, JACK, ALSA and LV2 parts): no missing
  standard includes found.

## History (newest first)

- 0.9.20 r1 (2027-01-01, the user: Ardour plugins, Sitala and DrumGizmo): written. Not built.
