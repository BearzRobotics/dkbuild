# mephisto-lv2

Mephisto (Hanspeter Portner, Open Music Kontrollers): an LV2 plugin that holds Faust code and compiles it just in
time with libfaust's LLVM backend while the host runs, so instruments and effects can be written and changed without
reloading the plugin. Eight plugins (`http://open-music-kontrollers.ch/lv2/mephisto#audio_1x1` ... `#audio_8x8`,
`#cv_1x1` ... `#cv_8x8`), MIDI and voice handling for instruments, a preset bank of five example programs, and an
OpenGL code editor (d2tk on nanovg and pugl, with a terminal widget on libvterm). The compiler runs in the host's
worker thread (the plugin requires `work:schedule`).

## Source

Tag 0.18.2 (2022-04-15, the latest release) from the author's sourcehut instance (git.open-music-kontrollers.ch,
which redirects to git.ventosus.ch). The archive has the meson subprojects in it (d2tk 0.1.1273 with pugl, nanovg,
linenoise and utf8.h; varchunk; props.lv2; ser_atom.lv2; timely.lv2): they are the author's own libraries, used as
subprojects only and not packaged elsewhere. Nothing is downloaded at build time.

## Decisions

- libfaust: the `faust` package (2.95.5, LLVM 23). meson.build probes libfaust's C API (`addSoundfile` in
  CInterface.h, `llvm-dsp-c.h`) and adapts. Arch builds 0.18.2 against the same faust with no patch. libvterm:
  packages/l/libvterm (0.3.3).
- Options named on the command line, as upstream's defaults: nanovg backend, pugl frontend, fonts through fontconfig.
  With fontconfig the Fira fonts are not copied into the bundle (as Arch, which removes them and links the system's):
  rundeps `fonts-firacode-ttf`. Fira Sans (labels) is not in the tree; fontconfig gives the best match, DejaVu Sans
  (`fonts-dejavu`, a TrueType font, which d2tk asks for and nanovg's stb_truetype reads).
- LTO stays on (meson.build's `b_lto=true`): mold links clang LTO objects through LLVMgold.so, which llvm-clang ships
  (cf. the liblc3 recipe).
- Tests: mephisto's own (faust compiles each preset's program; props.lv2's unit test; lv2_validate/lv2lint/reuse only
  when installed, they are not) and d2tk's core and widget tests. d2tk's five font tests are left out: they look for
  Fira Sans and Fira Code with fc-list, and Fira Sans is not packaged.
- No standalone program: no default-audio question. The plugin connects nothing itself.
- Upstream's `_dsp_init` logs `nouts` from `getNumInputsCDSPInstance` (a copy-paste slip): used only in that log line;
  left alone.

## AppStream add-on (files/org.fenriros.lv2.Mephisto.metainfo.xml)

Extends the hosts that load LV2 plugins: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`,
`org.audacityteam.Audacity3`.

## Not checked

Nothing was compiled: the host has no LV2, libvterm, GLEW or faust headers installed. Whether every host in the list
gives the worker feature the plugin requires was not checked (Ardour, Carla, Qtractor and Zrythm do).

## Licences

- mephisto, d2tk, varchunk, props.lv2, ser_atom.lv2, timely.lv2: Artistic-2.0.
- pugl: ISC; nanovg: Zlib; linenoise: BSD-2-Clause; utf8.h: Unlicense; stb parts in nanovg: MIT or public domain;
  build files and metadata: CC0-1.0. The Fira fonts in d2tk (OFL-1.1) are not installed.
- Installed: LICENSES/*.txt.

## History (newest first)

- 0.18.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
