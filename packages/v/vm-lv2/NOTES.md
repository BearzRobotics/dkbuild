# vm-lv2

Hanspeter Portner's (Open Music Kontrollers) VM: LV2 plugins with a programmable stack-based virtual machine that
computes up to 8 outputs from 8 inputs: one plugin each for control, CV, audio, atom and MIDI signals. The program is
edited in the OpenGL (nuklear/pugl) UI and saved with the plugin state. One bundle, `/usr/lib/lv2/vm.lv2`.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.14.0 (2021-04-14) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`).

props.lv2, timely.lv2 and `subprojects/nk_pugl` 0.1.173 (nuklear, pugl, the Cousine font) are in the tarball (git
subtree), so there is one source.

## Licences

- VM, props, timely: Artistic-2.0 (COPYING).
- pugl: ISC (installed as pugl.COPYING).
- nuklear.h: MIT or public domain (Unlicense), the user's choice.
- Cousine-Regular.ttf, installed in the bundle for the UI: SIL OFL 1.1 (the font's own name table says so; the
  tarball has no licence text for it, so files/Cousine-OFL.txt is installed).

## Build choices

- meson; `lv2libdir` defaults to `lib/lv2` under the prefix.
- CPU flags: none (`-fvisibility=hidden` only; no intrinsics).
- musl: props.lv2/props.h calls `basename()` without `<libgen.h>`; a sed adds the include (as sherlock-lv2).
- check: upstream's meson tests (`lv2_validate`, and `lv2lint -Ewarn` on the build directory), with
  `LV2_PATH=/usr/lib/lv2` so that lv2lint finds the specification bundles.
- Compiled on the host with clang against the repository's -devel packages (2027-01-02, not a dkbuild build): it
  builds with the sed, both meson tests pass.
- test.toml: lv2lint on the five installed plugins.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3
  (the `vm#audio` plugin has audio ports).

## History (newest first)

- 0.14.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
