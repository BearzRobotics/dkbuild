# patchance

Patchance (houston4444): a patchbay for JACK. It draws the programs' audio, MIDI and CV ports as boxes and the
connections as cables, and makes or breaks them by dragging; ALSA MIDI ports too when pyalsa is there. It is
RaySession's patchbay (HoustonPatchbay) as a program of its own. On FenrirOS it works on PipeWire's JACK
(python-jack-client opens PipeWire's libjack.so.0), like qpwgraph; Patchance shows JACK port metadata (pretty
names) and lets them be renamed. Python 3 on Qt 6 (PyQt6 through qtpy); no compiled code.

Source: release v1.4.0 (2026-04-11), the latest; the release's `-source.tar.gz` asset, which has the HoustonPatchbay
submodule in it. Licence: GPL-2.0-or-later (COPYING; HoustonPatchbay's LICENSE is GPL-2.0 too).


Bundled fonts (no licence texts in the tarball; their licences are in the licence field): the Ubuntu fonts
(Ubuntu-R, Ubuntu-C; Ubuntu Font Licence 1.0) in resources/fonts, compiled into the Qt resources, Roboto and Roboto
Condensed (Apache-2.0) in the "Yellow Boards" patchbay theme, DejaVu Sans Mono (Bitstream Vera licence with DejaVu's
public-domain changes) in the "Terminal" theme. The maintainer may want their licence texts installed (or the
themes pointed at fonts-roboto-ttf and a DejaVu package).

## Dependencies

Checked against INSTALL.md and the imports: PyQt6 (with QtSvg), qt6-qtsvg, qtpy, JACK-Client, pyalsa (recommended),
the Roboto font (default theme). INSTALL.md also lists pyliblo3 and git, copied from RaySession's list: Patchance
imports neither, so they are not dependencies. `xdg` is its own module (HoustonPatchbay's patchcanvas/xdg.py).
src/process_cb_builder.py (a cffi builder) is not used by anything. python-qtpy, python-jack-client and
python-pyalsa were written with raysession.

## Decisions

- Qt 6 (`QT_VERSION=6`, upstream's default). The tools by their FenrirOS names: pyuic6, lrelease6 and Qt 6's rcc.
  Patchance's own resource rule runs a bare `rcc` (not `$(RCC)`), so /usr/lib/qt6/libexec is put first on PATH for
  the build instead of changing the Makefile. The build step checks the generated resources and translations.
- The Makefile byte-compiles in $pkgdir; those .pyc would name the build directory: removed.
- Search words added to the desktop entry (upstream has none).

## Default audio

Patchance makes no sound and connects nothing by itself: it shows and edits the connections the user asks for. Not
tested on a running system.

## History (newest first)

- 1.4.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
