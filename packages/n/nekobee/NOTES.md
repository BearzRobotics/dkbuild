# nekobee

nekobee (Gordon JC Pearce): a DSSI soft synth after the Roland TB-303 bass line: one oscillator (saw or square), a
resonant filter with envelope modulation, decay and accent. Built here: the plugin `/usr/lib/dssi/nekobee.so` and
its GTK 2 editor `/usr/lib/dssi/nekobee/nekobee_gtk` (where DSSI hosts look for a plugin's GUI) with its knob and
switch pictures. Standalone use: `jack-dssi-host nekobee.so` (dssi) plays it with the editor.

## Source

Release 0.1.8 (tag `0.1.8`, 2010-09-12), the latest; GitHub's tag archive. The repository has a few later commits
(a desktop entry, an icon, the fix below), no later release.

## Build

Upstream builds with waf 1.5.18 (the `waf` file in the tarball, a Python 2 program; Python 2 is not packaged, and
waf 1.5 does not run on Python 3). The wscript is small: two targets with fixed source lists, the include paths
`.` and `src`, `-DHAVE_CONFIG_H`, pkg-config for dssi, liblo and gtk+-2.0, and a config.h with one define
(`INSTALL_DIR`, where the GUI finds its pictures). The recipe writes that config.h and compiles the two targets
with the same sources and flags in its build step; the install puts the files where the wscript does. `-lm` is
added to the plugin's link, as Debian's rules do through LINKFLAGS. No CPU flags.

## Source changes (setup, each with a check)

- `src/gui_main.h` defined the global `user_friendly_id` in the header: with -fno-common (clang's and GCC 10+'s
  default) every GUI file that includes it defines it, and the link fails. Upstream's own later fix (commit c953a8d,
  2021): `extern` in the header, the definition in gui_main.c.
- `src/gtkknob.c`, `src/gtkknob.h`: the knob widget's `gtk_knob_get_type()` kept its GType in a `guint`. A GType is a
  gsize, and a type registered at run time is a pointer to its type node: on x86-64 the value can be cut to 32 bits
  and the editor crash when it creates a knob. Made `GType` (as in the xsynth-dssi recipe, which has the same
  widget).

## Decisions

- The LV2 code in nekobee-dssi.c is unfinished upstream (`#if USE_LV2`, never defined, headers not shipped): not
  built.
- Debian's PATH_MAX patch is for the Hurd (musl has PATH_MAX); its link-flags patch is for the waf build.
- Debian installs a `nekobee` script that runs `jack-dssi-host nekobee.so`; not done here (no desktop entry in the
  release to go with it); the command is in this file and the plugin's README.
- The DSSI plugin is a module (dlopen), so there is no library and no -static.

## Default audio

A plugin only: its audio goes wherever its host sends it. Under `jack-dssi-host` (dssi) the outputs are connected to
the physical playback ports found with `JackPortIsPhysical | JackPortIsInput`, which PipeWire's libjack lists with
the default output first.

## AppStream add-on (files/org.fenriros.plugins.nekobee.metainfo.xml)

Extends the hosts that load DSSI plugins: `carla`, `lmms` (through its Carla instruments), `org.rncbc.qtractor`,
`com.rosegardenmusic.rosegarden` and `io.github.muse_sequencer.Muse`. Not `ardour9` or `org.zrythm.Zrythm`: no DSSI.

## Checked

On a scratch copy on the host: the setup ran (every check passed); every C file passes `clang -fsyntax-only
-march=x86-64` (clang 23) against the repository's gtk+2, glib, liblo and alsa-lib headers and dssi 1.1.1's `dssi.h`;
the plugin was compiled and linked with the build step's command and a small dlopen test loaded it, read its
descriptor ("nekobee", 9 ports) and instantiated it at 44100 Hz. Not checked: linking the GUI, running the editor,
anything under a host.

## Licences

GPL-2.0-or-later (COPYING).

## History (newest first)

- 0.1.8 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
