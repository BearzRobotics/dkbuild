# xmonk-lv2

Xmonk.lv2: Hermann Meyer's (brummer10, Guitarix) "LV2 toy", a sax-like voice from Faust's physical-model library
(a sawtooth through a bank of formant filters, `SFFormantModelBP` of physmodels.lib) whose vowel moves with the
mod wheel, with a stereo reverb and delay after it. Played from MIDI (note, pitch bend, mod wheel = vowel, sustain)
or from the UI's own keyboard and its note/gate/vowel controls; a scale selector. X11/Cairo UI drawn with libxputty.
One LV2 bundle, /usr/lib/lv2/Xmonk.lv2; no standalone program.

## Source

0.4 (2019-12-03) is the last release. Its asset Xmonk_0.4.tar.gz is the tag with the libxputty submodule in place
(libxputty is compiled in as a static library, as in the other brummer10 recipes, not packaged on its own).

## Licences

LICENSE is 0BSD, and so is libxputty (its LICENSE); libxputty's xdgmime is AFL-2.0 OR LGPL-2.0-or-later. But
plugin/Xmonk.cpp and Xmonk.ttl carry the Guitarix project's GPL-2.0-or-later header, and Xmonk.ttl's doap:license
says ISC. The files decide: `0BSD AND GPL-2.0-or-later AND (AFL-2.0 OR LGPL-2.0-or-later)`, as the binary is GPL-2+
as a whole. The Faust-generated dsp/*.cc carry no licence header; xmonk.cc is generated from physmodels.lib's
`SFFormantModelBP` (Mike Olsen, CCRMA; the Faust library declares an MIT-style STK-4.3 licence), which needs no more
than the notice in the source. The inventory's "0BSD (unverified)" is corrected here.

## Build choices

- `make LD=ld.bfd SSE_CFLAGS= STRIP=true INSTALL_DIR=/usr/lib/lv2`: Xmonk/Makefile adds -msse3 (or -msse2/-msse)
  -mfpmath=sse from /proc/cpuinfo (the build machine); empty, our CFLAGS decide (-march=x86-64). STRIP=true leaves
  stripping to the packager; INSTALL_DIR because the Makefile picks /usr/lib/lv2 only when `whoami` says root.
- This libxputty (2019) makes objects of its PNG images with a literal `ld -r -b binary`, which mold and lld cannot
  do with only binary inputs; a sed makes it `$(LD)` and the build passes `LD=ld.bfd` (hostdep binutils), as xtuner
  and gxplugins-lv2 do. libxputty's `ar` comes from binutils too.
- Xmonk_x11ui.c: `instantiate()` is declared with `const struct _LV2UI_Descriptor *`, the struct tag before LV2 1.18;
  with LV2 1.18 that is a different, incomplete type and clang rejects the descriptor initialiser
  (-Wincompatible-function-pointer-types is an error). A sed uses the `LV2UI_Descriptor` typedef, right for every LV2
  version; checked.
- Checked with clang/clang++ -fsyntax-only -march=x86-64 (libc++, musl) against the repository's LV2 (1.18.10),
  cairo and X11 headers: Xmonk.cpp, the UI (after the sed) and libxputty's C (with the xresources.h the build
  generates) compile; Xmonk.cpp warns only about a duplicate `extern`.

## Add-on

files/org.fenriros.lv2.Xmonk.metainfo.xml extends ardour9, carla, org.rncbc.qtractor, lmms and org.zrythm.Zrythm
(an instrument: not Audacity).

## History (newest first)

- 0.4 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
