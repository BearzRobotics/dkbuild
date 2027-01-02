# artyfx

OpenAV ArtyFX (Harry van Haaren, OpenAV Productions): a suite of "artist-friendly" LV2 effects with few controls and
an AVTK (Cairo, pugl) editor each. This release's manifest lists eleven: Bitta (bitcrusher), Della (tempo delay),
Ducka (sidechain ducker), Filta (low/high-pass), Kuiza (four-band EQ), Masha (beat masher), Panda
(compressor/expander), Roomy (reverb), Satma (saturator), Vihda (stereo widener), Whaaa (wah). Capta, Driva and Friza
are in the tree but commented out of manifest.ttl by upstream ("not ready"); they are compiled into artyfx.so but
hosts do not see them. One bundle, `/usr/lib/lv2/artyfx.lv2` (URIs `http://www.openavproductions.com/artyfx#NAME`).

## Source

Release release-1.3.1 (2021-01-15, the latest tag; GitHub openAVproductions/openAV-ArtyFX). AVTK and pffft are in
the tree. Nothing is downloaded at build time.

## Decisions

- **CMake, not Meson**: README.md says Meson is preferred, but meson.build builds only the DSP library (no
  `artyfx_ui.so`) while every .ttl names the editor; the CMake build (what upstream's PACKAGING gives, and Debian
  uses) builds both. `CMAKE_POLICY_VERSION_MINIMUM=3.5`: the files say `cmake_minimum_required(VERSION 2.6)`, which
  CMake 4 refuses.
- **AVTK's flags**: src/avtk/CMakeLists.txt *sets* CMAKE_C_FLAGS/CMAKE_CXX_FLAGS, dropping the build's flags (so
  the editors' toolkit was compiled without optimisation); a sed makes it add to them (checked with a grep).
- **CPU flags**: BUILD_SSE and AVTK add `-msse -msse2 -mfpmath=sse`, all part of the x86-64 baseline, so they are
  left. Upstream also adds `-g -O1` after the build's flags (-O1 wins); left as upstream.
- **Tests**: upstream has none (`!check`). test.toml runs Satma and Roomy over a sine in ffmpeg's lv2 filter.

## AppStream add-on (files/org.fenriros.lv2.ArtyFX.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Checked without a build (2027-01-02)

`clang++ -fsyntax-only -march=x86-64 -fPIC -msse2` (clang 23, musl, libc++) of every DSP, editor and AVTK source
(and `clang` of pugl_x11.c), with lv2-devel's, libsndfile's, Cairo's and X11's headers from repo/: no errors. An
empty `install(FILES ${modF} ...)` (there is no artyfx.lv2/modgui in the release) is accepted by CMake 4.5. Not
checked: linking (`-L./src/avtk -lavtk` relies on the build directory layout), running.

## Licences

- ArtyFX: GPL-2.0-or-later (LICENSE; the sources' headers say "or (at your option) any later version").
- src/dsp/rr (filters and waveshaper from ZynAddSubFX/Rakarrack, Nasca Octavian Paul): GPL-2.0-only ("version 2 of
  the GNU General Public License"), so artyfx.so as a whole is GPL-2.0-only.
- src/dsp/eq (Fons Adriaensen's filters): GPL-2.0-or-later; AVTK's pugl and src/dsp/zix: ISC.
- AVTK's pffft.cxx (Julien Pommier): the FFTPACK licence (BSD-style, no SPDX identifier: LicenseRef-pffft), its text
  in the file's header.

## History (newest first)

- 1.3.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
