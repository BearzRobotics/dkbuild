# xsynth-dssi

Xsynth-DSSI (Sean Bolton, after Steve Brookes' Xsynth): a classic analogue-style DSSI soft synth: two oscillators
(band-limited, with sync), a resonant filter, two envelopes, an LFO, mono and poly modes. Built here: the plugin
`/usr/lib/dssi/xsynth-dssi.so`, its GTK 2 editor `/usr/lib/dssi/xsynth-dssi/Xsynth_gtk` (where DSSI hosts look for
a plugin's GUI) and the patch banks in `/usr/share/xsynth-dssi` (factory and version 0.1 patches; the "friendly"
bank is built in and goes to the documentation as a file).

## Source

Release 0.9.4 (2010-09-23), the last; unmaintained. From the DSSI project's SourceForge files (configure generated,
libtool 2.2.6; no autoreconf: the generated configure works, and configure.in still asks for GTK+ 1.2's autoconf
macro as a fallback, which is not installed here).

## Source changes (setup, each with a check)

- `src/gtkknob.c`, `src/gtkknob.h`: the knob widget's `gtk_knob_get_type()` returned its GType as a `guint`. A
  GType is a gsize, and a type registered at run time is a pointer to its type node: on x86-64 the value can be cut
  to 32 bits and the editor crash when it creates a knob. The return type and the static are made `GType`. Debian's
  0002-Fix-GtkKnob-type-handling.patch fixes the same thing by switching to G_DEFINE_TYPE, but it also sets
  `parent_class = widget_class` (the knob's own class), which makes finalize and destroy call themselves; the
  smaller change here keeps upstream's parent class.

## Decisions

- The GTK 2 editor is built (the setup checks configure found GTK+ 2). Debian's 0001 patch (do not look for GTK 1)
  is not needed with the generated configure: the GTK 1 check runs only when GTK 2 is missing.
- configure adds `-O2 -fomit-frame-pointer -funroll-loops -finline-functions -ffast-math -Winline` for GCC-like
  compilers; no CPU flags.
- The DSSI plugin is a module (dlopen), so there is no library and no -static.

## Default audio

A plugin only: its audio goes wherever its host sends it.

## AppStream add-on (files/org.fenriros.plugins.xsynth-dssi.metainfo.xml)

Extends the hosts that load DSSI plugins: `carla`, `lmms` (through its Carla instruments), `org.rncbc.qtractor`,
`com.rosegardenmusic.rosegarden` and `io.github.muse_sequencer.Muse`. Not `ardour9` or `org.zrythm.Zrythm`: no DSSI.

## Checked

Every C file of the plugin and the GUI passes `clang -fsyntax-only -march=x86-64` (clang 23) against the
repository's gtk+2, glib, alsa-lib and liblo headers and dssi 1.1.1's `dssi.h`, before and after the setup's seds
(which were run on a scratch copy): no errors, no implicit declarations or pointer-type warnings.
The plugin was also compiled and linked on the host from its source list, and a small dlopen test loaded it, read
its descriptor and instantiated it at 44100 Hz. Not checked: configure (libtool 2.2.6), linking the GUI, running it
under a host.

## Licences

GPL-2.0-or-later (COPYING); the knob widget has parts from GTK+'s examples and gAlan, under the same licence.

## History (newest first)

- 0.9.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
