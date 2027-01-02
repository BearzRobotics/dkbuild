# string-machine

String Machine (Jean Pierre Cimalando, jpcima): a virtual-analog string ensemble synthesizer (Solina-style divide-down
oscillators, filters, three-phase "ensemble" chorus), after a digital model by Peter Whiting; DPF with a Cairo editor.
One instrument, `String machine` (`http://jpcima.sdf1.org/lv2/string-machine`), as LV2 (`/usr/lib/lv2/string-machine.lv2`,
with its editor) and VST2 (`/usr/lib/vst/string-machine-vst.so`). Unmaintained since 2019, but complete.

## Source

Release v0.1.0 (the only release; GitHub jpcima/string-machine): the release's own source tarball, which includes the
dpf submodule, unlike GitHub's tag archive. Nothing is downloaded at build time.

## Decisions

- **NOOPT=true SKIP_STRIPPING=true** (as stone-phaser, same author and DPF era): DPF's default
  `-O3 -mtune=generic -msse -msse2` becomes `-O2 -ffast-math` with no CPU flags, our CFLAGS follow; stripping is the
  packager's. This DPF has no `CLANG` switch.
- **Formats**: upstream's Makefile's (TARGETS lv2, vst): LV2 with editor and VST2 (DPF's VeSTige header, no Steinberg
  SDK). No JACK standalone, so no default-audio question.
- **Install by hand**: upstream's Makefile has no install target; the LV2 bundle (with the .ttl files DPF's
  generate-ttl.sh writes at build time, a native run of lv2_ttl_generator on the built plugin) and the VST2 library
  are copied from bin/.
- **Tests**: upstream has none (`!check`). test.toml lists the LV2 bundle with lv2ls and has Carla's scanner load
  both plugins.

## AppStream add-on (files/org.fenriros.plugins.StringMachine.metainfo.xml)

Extends the hosts that load LV2/VST2 instruments: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`.

## Checked without a build (2027-01-02)

`make -k -j2 NOOPT=true SKIP_STRIPPING=true` with clang 23 (libc++) against the repository's cairo and X11 headers
in a scratch copy: DGL (Cairo), the DPF LV2/VST2 wrappers, the lv2_ttl_generator and all of the plugin's sources
(DSP, editor, artwork, fontstash) compiled with warnings only and no source change; only the final links failed,
because the scratch sysroot's cairo.pc could not be resolved (expat.pc missing there), which a build root does not
have. Not checked: linking, the ttl generator run, running.

## Licences

- String Machine: BSL-1.0 (LICENSE).
- thirdparty/vco (OscillatorBlepRect, after Fons Adriaensen's code): GPL-2.0-or-later (its COPYING and SPDX line), so
  the binaries as distributed are GPL-2.0-or-later as a whole; likewise DPF's VeSTige header in the VST2 library.
- DPF: ISC (dpf/LICENSE). thirdparty/blink (DenormalDisabler.h): BSD-2-Clause; fontstash: Zlib; stb_truetype: MIT
  (or public domain).
- The editor's fonts, compiled into the plugin (artwork/, Artwork.cpp): ProggySquare.ttf (Tristan Grimmer, the
  Proggy fonts' MIT-style licence) and **Crisp.ttf** ("by Chris Pine", 2003): no licence in the tree or in the font's
  name table; it is a freeware font of unstated terms (`LicenseRef-Crisp-font`). **Maintainer decision**: accept
  it as upstream distributes it, or replace it. Neither font's licence text is in the tree.
- Installed: LICENSE, DPF's, vco's, blink's, fontstash's and stb's licence files.

## History (newest first)

- 0.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
