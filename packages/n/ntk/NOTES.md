# ntk

NTK, the Non ToolKit (Jonathan Moore Liles for the Non suite; now kept at github.com/linuxaudio/ntk): a fork of
FLTK 1.3.0 that draws with Cairo, with transparent and overlapping widgets, themes and a few new widgets. Headers in
/usr/include/ntk/FL (so it lives beside FLTK), libraries libntk, libntk_images and libntk_gl (shared and static),
pkg-config files ntk, ntk_images, ntk_gl, and the programs ntk-fluid (FLUID for NTK) and ntk-chtheme. waf.

Written as a dependency of rakarrack-plus (batch 27 of docs/audio-plugins.md): its whole-rack LV2 plugin
(Rakarrack-Plus.lv2) has an NTK editor. docs/audio-plugins.md also lists it for sorcer, fabla, infamousplugins,
luppp and non-xt.

## Source

Tag v1.3.1001 (2021-01-28, the latest; GitHub linuxaudio/ntk). docs/audio-plugins.md calls NTK "snapshot only", but
the repository has two version tags, v1.3.1000 and v1.3.1001 (the commit "Bump version."), so this is a release.
Nothing is downloaded at build time.

## Decisions

- **waf 2.0.25** instead of the bundled 2.0.18, whose waflib imports `imp` (gone since Python 3.12; checked here:
  `./waf --help` fails with "No module named 'imp'", and with 2.0.25 it reads the wscript). The same waf file as the
  aubio recipe.
- **--enable-gl**: builds ntk_gl (GLU); upstream installs ntk_gl.pc whether or not the library is built.
- **Static and shared**: the wscript's makelib builds both for every library.
- **ldconfig**: the wscript runs /sbin/ldconfig after install unless `$DESTDIR` is set; the install line sets it.
- **`register`**: src/fl_draw.cxx uses the `register` storage class, which C++17 (clang's default; the wscript sets
  no -std) rejects; the setup's sed drops the keyword (checked with a grep). The other uses (Fl_arg.cxx) are in
  Windows/macOS-only code.
- No CPU flags upstream.

## Checked without a build (2027-01-02)

The 187 sources of libntk, libntk_images, ntk-fluid and ntk-chtheme were syntax-checked with
`clang++ -fsyntax-only -march=x86-64` (clang 23, musl, libc++) against the X11, Xft, Cairo, fontconfig, freetype,
libpng and libjpeg headers from repo/ and a hand-written config.h with the wscript's defines: one error, the
`register` above; with the sed, none. The GL sources were not checked. Not checked: waf configure, linking.

## Licences

LGPL-2.0 with FLTK's exceptions (COPYING: FLTK's licence; README: "NTK has the same license as FLTK").

## History (newest first)

- 1.3.1001 r1 (2027-01-01, the user: every plugin for the audio apps): written as rakarrack-plus's dependency. Not
  built.
