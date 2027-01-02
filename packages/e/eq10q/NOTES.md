# eq10q

EQ10Q (Pere Ràfols Soler, sapista): LV2 plugins with GTK 2 (gtkmm) editors.

- **EQ10Q** parametric equalizers, 1, 4, 6 and 10 bands, mono and stereo (`http://eq10q.sourceforge.net/eq/eq10qm`
  ...): LPF/HPF of order 1 to 4, shelving, peaking and notch bands, a live frequency response plot (FFTW), A/B
  settings, VU meters, mid/side on the stereo ones.
- **CS10Q** compressor and **GT10Q** gate/expander, mono and stereo, with and without external side chain.
- **BassUp** (bass enhancer) and the L/R to M/S and M/S to L/R matrices.

All in one bundle, `/usr/lib/lv2/EQ10QPlugins.lv2`. Since 2.3 the editors are shown through a small UI bridge
(falkTX's lv2-gtk-ui-bridge, in the tree): the bundle declares an X11 UI (`eq10q-gtk-ui-bridge.so`), which starts
the GTK 2 helper program `eq10q-gtk2-ui-bridge` (in the bundle; it loads the gtkmm editor through lilv) and embeds
its window, so hosts without GTK 2 support (Ardour 9, Carla, ...) show the editors.

## Source

Release "2.3" (2026-09-26, the latest; GitHub sapista/eq10q). Its tag is named `eq10q`, not after the version, so the
recipe takes the archive of the commit the tag points to (1cac482, "minor gui fix") rather than the tag archive: a tag
of that name is likely to be moved to the next release. The release's asset (EQ10QPlugins.zip) is a binary bundle
for Debian 13. No submodules; nothing is downloaded at build time.

## Decisions

- **Our compiler flags kept** (sed in CMakeLists.txt): it `set()`s CMAKE_C_FLAGS and CMAKE_CXX_FLAGS to fixed
  strings, dropping the ones dkbuild passes. Ours are prepended; upstream's `-O3 -msse -mfpmath=sse` stay (SSE is
  part of the x86-64 baseline, no run-time dispatch needed). `-finline-functions-called-once` is a GCC option that
  clang ignores with a warning.
- **Install by copying the bundle**: upstream has no install rule (readme.md: copy `bin/EQ10QPlugins.lv2`). The
  install script checks the 17 DSP libraries, 4 editors, the bridge and the artwork first.
- Features: everything upstream builds (editors, bridge, FFT plot); nothing is turned off.
- No standalone program: no default-audio question.

## AppStream add-on (files/org.fenriros.lv2.EQ10Q.metainfo.xml)

Extends the hosts that load its LV2 effects: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`,
`org.audacityteam.Audacity3`.

## Checked without a build (2027-01-02)

`clang -std=c99 -fsyntax-only -march=x86-64 -msse -mfpmath=sse` (clang 23, musl) of the DSP (eq.c, dynamics.c and
midside_matrix.c with their CMake variables filled in, bassup.c, dsp/*.c), `clang -std=c11` of the bridge
(ui-server.c, ui-client.c with GTK 2, lilv and X11 headers from repo/), and `clang++ -std=c++11` (libc++) of every
editor and widget source against gtkmm 2.24.5's headers (from its tarball; gtkmm2.4 is not built yet) and
glibmm/pangomm/cairomm/atkmm/sigc++ from repo/: no errors. Not checked: linking, running, the editors' behaviour.

## Tests

No suite upstream (`!check`). test.toml runs the mono 10-band equalizer through ffmpeg's lv2 filter.

## Licences

- EQ10Q: GPL-3.0-or-later (COPYING; source headers say "version 3 of the License, or (at your option) any later").
- lv2-gtk-ui-bridge: ISC (its COPYING, David Robillard's text; the sources say Filipe Coelho, ISC).

## History (newest first)

- 2.3 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
