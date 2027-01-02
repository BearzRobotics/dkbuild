# hexter

hexter (Sean Bolton): a Yamaha DX7 emulation as a DSSI soft synth: six-operator FM with the DX7's 32 algorithms,
envelope and LFO behaviour, and its patch format. It reads DX7 32-voice sys-ex banks and receives patch edits over
ALSA MIDI sys-ex. Built here: the plugin `/usr/lib/dssi/hexter.so`, its GTK 2 editor `hexter_gtk` (with the
"retro" DX7 front-panel editor and the graphical one) and the text interface `hexter_text` (readline), both in
`/usr/lib/dssi/hexter/` where DSSI hosts look for a plugin's GUI, and the factory banks in `/usr/share/hexter`
(DX7 and TX7 ROMs, the FB-01 ROMs converted). `extra/default_patches.dx7` (the built-in patches as a bank file) and
the screenshots go to the documentation.

## Source

Release 1.1.1 (tag `version_1.1.1`, 2021-01-02), the latest; the release tarball from GitHub (configure generated
with libtool 2.4.6, so no autoreconf). The inventory (docs/audio-plugins.md) names github.com/theabolton/hexter; the
README's home is github.com/smbolton/hexter, the same repository under the author's other account.

## Decisions

- Both user interfaces: `--with-gtk2` (the default) and `--with-textui`. Debian builds the text one only (it dropped
  GTK 2); gtk+2 is packaged here. `--with-textui` links `-lreadline -lcurses`; ncurses provides `libcurses.so` as a
  linker script to libncursesw.
- Fixed-point rendering (upstream's default; `--enable-floating-point` is an option for testing).
- configure adds `-O2 -fomit-frame-pointer -funroll-loops -finline-functions -ffast-math` for GCC-like compilers;
  no CPU flags.
- No source changes. Debian's two patches are not needed: PATH_MAX (for the Hurd; musl has it) and removing the
  GTK 2 autoconf macro (they autoreconf without GTK 2; the generated configure is used here).
- The DSSI plugin is a module (dlopen), so there is no library and no -static.

## Default audio

A plugin only: its audio goes wherever its host sends it. The GUI uses ALSA MIDI only to receive sys-ex patch
edits (off by default, on the Configuration tab).

## AppStream add-on (files/org.fenriros.plugins.hexter.metainfo.xml)

Extends the hosts that load DSSI plugins: `carla`, `lmms` (through its Carla instruments), `org.rncbc.qtractor`,
`com.rosegardenmusic.rosegarden` and `io.github.muse_sequencer.Muse` (both built with DSSI). Not `ardour9` or
`org.zrythm.Zrythm`: no DSSI.

## Checked

Every C file (plugin, GTK GUI, text UI) passes `clang -fsyntax-only -march=x86-64` against the repository's
gtk+2, glib, alsa-lib, liblo, readline and ncurses headers and dssi 1.1.1's `dssi.h`, with no errors (clang 23; only
warnings: alsa's `#warning` for `<alsa/seq_event.h>`, K&R definitions in the text UI, GTK deprecations).
The plugin was also compiled and linked on the host from its source list, and a small dlopen test loaded it, read
its descriptor and instantiated it at 44100 Hz. Not checked: configure, linking the GUIs, running it under a host.

## Licences

GPL-2.0-or-later (COPYING). The ROM banks are Yamaha's factory patches, as shipped by upstream (and Debian).

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
