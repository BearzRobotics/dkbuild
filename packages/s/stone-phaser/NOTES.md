# stone-phaser

Stone Phaser (Jean Pierre Cimalando, jpcima): an analogue phaser modelled on the Electro-Harmonix Small Stone, with
its colour switch (stronger phasing) and feedback controls, written in Faust (the generated C++ is in the tarball)
on DPF, with a Cairo editor. Two plugins, mono `Stone phaser` (`http://jpcima.sdf1.org/lv2/stone-phaser`) and
`Stone phaser stereo` (`http://jpcima.sdf1.org/lv2/stone-phaser-stereo`), each as LV2 (`/usr/lib/lv2/*.lv2`, with
the editor and the MOD devices' modgui), VST2 (`/usr/lib/vst/*-vst.so`) and LADSPA (`/usr/lib/ladspa/*-ladspa.so`).
Unmaintained since 2019, but complete.

## Source

Release v0.1.2 (2019-09-28, the latest tag; GitHub jpcima/stone-phaser): the release's own source tarball, which
has the dpf submodule (DISTRHO/DPF e69074e, the commit the tag records) in it, unlike GitHub's tag archive, and the
Faust output in `plugins/*/gen/`. Nothing is downloaded at build time; faust/faustpp are not needed (`make dsp`
would regenerate gen/, the build does not).

## Decisions

- **DPF-bypass.patch**: upstream's own patch to its DPF (resources/patch/), which upstream's CI applies
  (`.travis.yml`: `patch -d dpf -p1 -i resources/patch/DPF-bypass.patch`); without it PhaserUI.cpp prints a
  `#pragma message` asking for it. It tells the LV2 editor that hosts send the bypass value inverted (DISTRHO/DPF#150),
  so the footswitch is drawn the right way round. Applied in setup, checked with a grep.
- **NOOPT=true SKIP_STRIPPING=true** (as zam-plugins): DPF's default `-O3 -mtune=generic -msse -msse2` is replaced by
  `-O2 -ffast-math` with no CPU flags, and our CFLAGS follow; stripping is the packager's. This 2019 DPF has no
  `CLANG` switch (the compiler detection came later).
- **Formats**: upstream's defaults, LV2 (with editor), VST2 (DPF's VeSTige header, no Steinberg SDK) and LADSPA;
  JACK standalone and DSSI are off upstream (BUILD_JACK/BUILD_DSSI false), so there is no program and no
  default-audio question.
- **Tests**: upstream has none (`!check`). test.toml runs both LV2 plugins over a sine in ffmpeg's lv2 filter.

## AppStream add-on (files/org.fenriros.plugins.StonePhaser.metainfo.xml)

Extends the hosts that load its effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` and
`org.audacityteam.Audacity3` (LV2; Audacity 3 also LADSPA).

## Checked without a build (2027-01-02)

`clang++ -std=gnu++0x -fsyntax-only -march=x86-64 -fPIC` (clang 23, musl, libc++), with the Cairo and X11 headers
from repo/, after the DPF patch: DGL's Cairo sources (Application, Color, Geometry, ImageBase, Resources, Widget,
Cairo, WidgetPrivateData, Window with pugl), DistrhoPluginMain.cpp for LV2, VST and LADSPA, DistrhoUIMain.cpp for LV2
and VST, and both plugins' own sources (DSP, editor, artwork, fontstash, Cairo wrappers): no errors. Not checked:
linking, the ttl generator run (it dlopens the built plugin at build time), running.

## Licences

- Stone Phaser: BSL-1.0 (LICENSE).
- DPF: ISC (dpf/LICENSE); its VeSTige header (dpf/distrho/src/vestige/vestige.h, in the VST2 plugins):
  GPL-2.0-or-later, so the VST2 binaries as distributed are GPL-2.0-or-later as a whole.
- thirdparty/blink (DenormalDisabler.h, Apple/Google): BSD-2-Clause; fontstash: Zlib; stb_truetype: MIT (its
  LICENSE's first option; the alternative is public domain).
- The editor's font, CooperHewitt-Medium.otf (compiled into Artwork.cpp): SIL OFL 1.1 (Cooper Hewitt's release; the
  licence text is not in the tree).
- Installed: LICENSE, DPF's, blink's, fontstash's and stb's licence files.

## History (newest first)

- 0.1.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
