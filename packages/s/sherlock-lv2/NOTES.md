# sherlock-lv2

Hanspeter Portner's (Open Music Kontrollers) Sherlock: three LV2 plugins that show what passes through them, with an
OpenGL (nuklear/pugl) UI: the Atom Inspector (any LV2 atom event, as Turtle), the MIDI Inspector and the OSC
Inspector. Events pass through unchanged. One bundle, `/usr/lib/lv2/sherlock.lv2`. Named `-lv2` because the tree's
`sherlock` is an unrelated OSINT tool.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.28.0 (2021-04-14) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`). The GitHub mirror has no tags.

The bundled parts are in the tarball (git subtree, not submodules), so the recipe has one source: props.lv2,
osc.lv2, ser_atom.lv2 (OMK headers) and `subprojects/nk_pugl` 0.1.173 (nuklear, pugl and the Cousine font).

## Licences

- Sherlock, props/osc/ser_atom: Artistic-2.0 (COPYING).
- pugl: ISC (installed as pugl.COPYING).
- nuklear.h: MIT or public domain (Unlicense), the user's choice (its licence section).
- Cousine-Regular.ttf, installed in the bundle for the UI: SIL OFL 1.1 (the font's own name table: "Digitized data
  copyright (c) 2010 Google Corporation", "Licensed under the SIL Open Font License, Version 1.1"). The tarball has no
  licence text for it, so files/Cousine-OFL.txt (the OFL text with that notice) is installed beside COPYING.

## Build choices

- meson; `lv2libdir` defaults to `lib/lv2` under the prefix: `/usr/lib/lv2/sherlock.lv2`.
- The UI is nk_pugl (OpenGL through GLEW/GLU, X11, Xext), compiled into `sherlock_nk.so` from the subproject's
  sources (no library of its own); sratom serialises atoms for the Atom Inspector.
- CPU flags: none (meson.build adds `-fvisibility=hidden` only; no intrinsics).
- musl: props.lv2/props.h calls `basename()` without `<libgen.h>` (glibc declares a GNU one in `<string.h>`); a sed
  adds the include. The same header is in moony-lv2, vm-lv2 and eteroj-lv2.
- check: upstream's meson tests run `lv2_validate` (lv2 + sord) over the .ttl files and `lv2lint -Ewarn` over the
  three plugins in the build directory. Both need the LV2 specification on `LV2_PATH` (without it lv2lint fails
  "Plugin LV2_PATH" / "UI Toolkit"), so check sets `LV2_PATH=/usr/lib/lv2`. This is why lv2lint is a hostdep.
- Compiled on the host with clang against the repository's -devel packages (2027-01-02, not a dkbuild build): it
  builds with the sed, and both meson tests pass; lv2lint passes on the installed bundle too.
- test.toml: lv2lint on the three installed plugins.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity
  (these plugins have no audio ports).

## History (newest first)

- 0.28.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
