# moony-lv2

Hanspeter Portner's (Open Music Kontrollers) Moony: LV2 plugins that run a Lua 5.4 script in the audio thread to
filter or generate control values, MIDI, OSC and other LV2 atom events ("realtime Lua as programmable glue"). Nine
plugin variants by port layout (`c1xc1` = 1 control in and out, `a4xa4` = 4 atom ports in and out, `c2a1xc2a1`, ...),
an OpenGL (nuklear/pugl) UI with a script editor, presets and a manual (`manual.html` in the bundle). One bundle,
`/usr/lib/lv2/moony.lv2`.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.40.0 (2021-07-15) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`).

Everything bundled is in the tarball (git subtree, not submodules), so there is one source: Lua 5.4.3, LPeg 1.0.2,
TLSF 3.0 (the realtime allocator), tiny-AES128-C, lhf's lbase64/lascii85/lcomplex/lmathx/lrandom, OMK's headers
(canvas, ext_ui, osc, props, ser_atom, timely, varchunk, xpress), `subprojects/nk_pugl` 0.1.179 and
`subprojects/d2tk` 0.1.1259.

## Bundled Lua

Lua 5.4.3 is compiled into the plugin on purpose: moony opens only base, coroutine, table, string, math, utf8, debug
and its own modules (no `io`, no `os`: scripts cannot touch files or run programs), gives each instance a TLSF memory
pool so the audio thread never calls malloc, and links LPeg and the lhf modules statically. The build has no option
for a system Lua, and the tree's Lua is not built this way. Lua 5.4.3 has fixed bugs upstream (5.4.4 onwards), but
they matter only to scripts the user writes.

## d2tk, libvterm and the UIs

moony has two UIs: the OpenGL one (nk_pugl, `build-opengl-ui`, on by default) and upstream's newer d2tk one
(`build-next-ui`, off by default upstream). The recipe keeps upstream's choice: the OpenGL UI. meson.build calls
`subproject('d2tk')` whichever UI is chosen, and d2tk asks for libvterm unconditionally, so libvterm is a builddep
(written for this: packages/l/libvterm). d2tk is compiled only for its own tests (`build-tests`, on), so two musl fixes
are needed in it (below). Turning on the d2tk UI would install `moony_d2tk.so` and the Fira fonts; it was not tried.

## Licences

- Moony and the OMK headers: Artistic-2.0 (COPYING).
- Lua 5.4.3, LPeg: MIT (their notices, in lua.h and lpeg.html, are installed as lua.LICENSE and lpeg.LICENSE.html).
- tiny-AES128-C: Unlicense (installed).
- TLSF 3.0 and lhf's modules: public domain (their headers).
- pugl: ISC (pugl.COPYING); nuklear.h: MIT or Unlicense.
- Cousine-Regular.ttf, installed for the UI: SIL OFL 1.1 (the font's own name table; files/Cousine-OFL.txt is
  installed, the tarball has no licence text for it).
- d2tk (Artistic-2.0), nanovg (zlib), linenoise (BSD-2-Clause) and the Fira fonts (OFL) are not installed (d2tk UI
  off).

## Build choices

- meson with `-Dbuild-inline-disp=true`: the plugins draw an inline display in Ardour's mixer strip with cairo
  (off by default upstream; built, as the rule says). `lv2libdir` defaults to `lib/lv2` under the prefix.
- `build-tests` (on by default) builds `moony_test`, which also generates `manual.html` during the build; its
  script reads `../VERSION` and `../manual/…`, so the build directory must be a direct child of the source
  (%meson's `build` is).
- CPU flags: none (`-fvisibility=hidden` and warning flags; no intrinsics used; nanovg's stb_image has SSE2 code
  behind `__SSE2__`, which x86-64 has, and is not compiled with the d2tk UI off).
- musl, three seds:
  - props.lv2/props.h: `basename()` without `<libgen.h>` (as sherlock-lv2);
  - subprojects/d2tk/d2tk/core.h: `ssize_t` needs `<sys/types.h>` on musl;
  - subprojects/d2tk/src/base_pty.c: a `pthread_t` stored in a `ptrdiff_t` (musl's `pthread_t` is a pointer): casts.
- check: moony's four Lua tests, d2tk's two, `lv2_validate` and `lv2lint` (upstream runs it without -Ewarn here),
  with `LV2_PATH=/usr/lib/lv2` so that lv2lint finds the specification bundles.
- Compiled on the host with clang against the repository's -devel packages and libvterm 0.3.3 (2027-01-02, not a
  dkbuild build): with the four seds it builds and all eight meson tests pass; lv2lint passes on the installed
  bundle. Once, under four parallel builds, clang crashed (signal 11) compiling tiny-AES128-C/aes.c; the same file
  compiled on the retry. Noted in case it comes back.
- test.toml: lv2lint on four of the installed plugins.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity
  (no audio ports).

## History (newest first)

- 0.40.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
