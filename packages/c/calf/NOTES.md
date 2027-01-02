# calf

Calf Studio Gear: LV2 plugins in one bundle (/usr/lib/lv2/calf.lv2, links to the module /usr/lib/calf/libcalf.so and
the GUI module libcalflv2gui.so): Monosynth, Organ, Fluidsynth, Wavetable; chorus, phaser, flanger, pulsator,
ring modulator, rotary speaker, tape simulator, vinyl; reverb, vintage/compensation/reverse delay; compressors
(plain, sidechain, multiband, mono), deesser, gates, limiters (plain, multiband, sidechain), transient designer;
filters, emphasis, vocoder; 5/8/12/30-band equalizers; saturator, crusher, psyclipper, exciter, bass enhancer,
stereo tools, Haas enhancer, multiband enhancer, multispread, mono, crossovers; analyzer and pitch (tuner). Also
`calfjackhost`, a standalone JACK rack for the same plugins, with calf.desktop, and the presets, manuals (HTML in
/usr/share/doc/calf) and seven small noise SoundFonts (share/calf/sf2).

Release 0.90.9 (tag of 2025-12-30, the latest; upstream publishes tags, no GitHub release objects and no tarball on
calf-studio-gear.org for it). CMakeLists.txt says `VERSION_STAGE "alpha"`, but that string is only for CPack's
package name and the project calls 0.90.9 a release (Repology's newest); left as is.

## Toolkit

The 0.90.x GUI (the LV2 UIs and calfjackhost) is GTK 2 (gtk+-2.0 >= 2.12 with cairo), which the tree has (gtk+2);
upstream's GTK 3 work is not released. Fluidsynth is required when the GUI is built (the Fluidsynth plugin).

## Licences

Plugin and GUI code LGPL-2.1-or-later (COPYING; headers say "Lesser General Public License, version 2 or later");
the JACK host and session code (jackhost, host_session, session_mgr, gtk_session_env, preset_gui, ...)
GPL-2.0-or-later (COPYING.GPL); src/pffft.c (Julien Pommier, FFTPACK licence) BSD-3-Clause-style; images, icons and
sounds CC-BY-SA-4.0 (COPYING.ASSETS). All three licence files installed.

## Build choices

- CMake. WANT_SSE (adds -msse -mfpmath=sse) stays OFF, upstream's default: our CFLAGS decide the CPU. Upstream adds
  `-ffast-math -finline-limit=80 -finline-functions -finline-functions-called-once` to everything; the two inline
  limits are GCC options that clang accepts and ignores (with a warning). No upstream source is changed.
- WANT_LASH=OFF: LASH is not in the tree. It is dead (last release 0.5.4 in 2007, 0.6.0 never left release
  candidates), needs the old ALSA sequencer session model, and Arch, Alpine and Debian build Calf without it. Calf's
  JACK host works without it (it is only session saving through a LASH server). Written here as the stated reason.
- WANT_SORDI: at install, calfmakerdf writes the .ttl files and `sordi` (sord, a hostdep) checks them.
- Search words: calf.desktop's Keywords ("Audio,Plug-in;Effect;Instrument;") get
  `plugins;effects;synthesizer;reverb;equalizer;compressor;lv2;` appended (friture's block, with a grep check).
- Default audio devices (2027-01-01, the user): calfjackhost connects a chain given on its command line
  (`calfjackhost reverb ! eq5`) to `system:capture_1/2` and `system:playback_1/2` (CALF_IN_1/2, CALF_OUT_1/2 override);
  otherwise nothing. PipeWire's libjack (1.6.12) resolves `system:` port names to the default source's and sink's ports
  (pipewire-jack.c: is_port_default and the port.system alias), so that is the desktop's default device. No change.
- UIs: the LV2 UIs are GTK 2 (ui:GtkUI, in-process) plus an external-UI variant; Ardour shows GTK 2 UIs natively.
  Hosts built on Qt show them only through suil's wrappers or their own bridges (Carla has a GTK 2 bridge); otherwise
  the host's generic controls. X11 only: on Wayland through XWayland. The DSP needs no display.
- An AppStream add-on (files/org.fenriros.lv2.calf.metainfo.xml) extends `ardour9` (Ardour 9's desktop file) and
  `org.audacityteam.Audacity`.

## History (newest first)

- 0.90.9 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
