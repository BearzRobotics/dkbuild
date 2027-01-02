# midi-matrix-lv2

Hanspeter Portner's (Open Music Kontrollers) MIDI Matrix: one LV2 plugin, the Channel Filter, whose OpenGL
(nuklear/pugl) UI is a 16x16 matrix of MIDI channels: block channels, copy one channel's events to several, or move
them to another channel. One bundle, `/usr/lib/lv2/midi_matrix.lv2`.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.30.0 (2021-04-14) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`).

`subprojects/nk_pugl` 0.1.173 (nuklear, pugl, the Cousine font) is in the tarball (git subtree), so there is one
source.

## Licences

- MIDI Matrix: Artistic-2.0 (COPYING).
- pugl: ISC (installed as pugl.COPYING).
- nuklear.h: MIT or public domain (Unlicense), the user's choice.
- Cousine-Regular.ttf, installed in the bundle for the UI: SIL OFL 1.1 (the font's own name table says so; the
  tarball has no licence text for it, so files/Cousine-OFL.txt is installed).

## Build choices

- meson; `lv2libdir` defaults to `lib/lv2` under the prefix.
- CPU flags: none (`-fvisibility=hidden` only; no intrinsics).
- No upstream source is changed (no props.lv2 here, so none of the basename fix of the other OMK recipes).
- check: upstream's meson tests (`lv2_validate`, and `lv2lint -Ewarn` on the build directory), with
  `LV2_PATH=/usr/lib/lv2` so that lv2lint finds the specification bundles.
- Compiled on the host with clang against the repository's -devel packages (2027-01-02, not a dkbuild build): no
  change needed, both meson tests pass.
- test.toml: lv2lint on the installed plugin.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity
  (no audio ports).

## History (newest first)

- 0.30.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
