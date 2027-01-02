# gxplugins-lv2

GxPlugins.lv2: Hermann Meyer's (brummer10) and the Guitarix team's standalone LV2 pedals and amps, made to go with
Guitarix: 43 bundles, each a git submodule of its own repository, each a plugin with an X11/Cairo UI. Overdrives
(GxBottleRocket, GxDOP250, GxGuvnor, GxHotBox, GxSD1, GxSD2Lead, GxValveCaster, GxBoobTube, GxShakaTube,
GxBaJaTubeDriver, GxTimRay, GxLuna, GxSloopyBlue, GxEternity, GxClubDrive, ...), fuzzes and distortions (GxAxisFace,
GxFz1b, GxFz1s, GxKnightFuzz, GxSunFace, GxSuperFuzz, GxVintageFuzzMaster, GxVoodoFuzz, GxSuppaToneBender, ...),
amps (GxPlexi, GxSVT, GxBlueAmp, GxSupersonic, GxUVox720k, GxVmk2, GxEpic, GxMicroAmp, GxVBassPreAmp, GxHyperion,
GxUltraCab), GxQuack (auto-wah), GxSlowGear (volume swell), GxSaturator, GxToneMachine, GxCreamMachine, GxHeathkit,
GxLiquidDrive, GxTubeDistortion.

## Source

v1.0 (2023-01-19) is the newest release (the "master" release on GitHub is a pre-release built from a branch, not
used). Its asset gxplugins_1.0_src.tar.bz2 (66 MB; 82 MB unpacked, mostly the Faust-generated tables) is the tag with
all 43 submodules in place at the commits the tag records, so no submodule is listed separately. The size was opted in
with the other large downloads (the maintainer, 2027-01-01). The tarball's debian/ directory is not used.

## Not the same as guitarix-lv2

guitarix (packages/g/guitarix) ships its own LV2 plugins in guitarix-lv2: 72 bundles (gx_amp, gxtuner, gx_fuzzface,
gxts9, ...). GxPlugins.lv2's 43 bundle directories (gx_plexi.lv2, gx_sd1sim.lv2, gx_ampegsvt.lv2, ...) were compared
with guitarix 0.47.0's trunk/src/LV2 list: no directory name is shared, so the two packages install no common file, and
GxPlugins' URIs (http://guitarix.sourceforge.net/plugins/gx_NAME_#_NAME_) follow its own bundle names. Some models
exist in both under other names and other code (e.g. guitarix's gxts9 and GxSD1 are different pedals); both can be
installed. Nor does it clash with tonetwistplugs (urn:brummer10:boobtube in boobtube.lv2 against gx_boobtube.lv2).

## Licences

The top LICENSE and every bundle's LICENSE are GPL-3; the sources say GPL "version 2, or (at your option) any later
version" (135 files), and the bundled zita-resampler copies GPL-3.0-or-later (52 files): GPL-2.0-or-later AND
GPL-3.0-or-later, GPL-3.0-or-later as a whole.

## Build choices

- `make LD=ld.bfd SSE_CFLAGS= STRIP=true INSTALL_DIR=/usr/lib/lv2` (the top Makefile runs each bundle's Makefile):
  - the UIs' PNG images become objects with `$(LD) -r -b binary` and errors ignored; lld cannot (no emulation, no ELF
    input), GNU ld (binutils) can, as for guitarix. The install step checks every bundle's _ui.so.
  - SSE_CFLAGS: read from /proc/cpuinfo (-msse3 -mfpmath=sse on most machines); empty, our CFLAGS decide
    (-march=x86-64).
  - STRIP=true leaves stripping to the packager; INSTALL_DIR because the Makefiles pick /usr/lib/lv2 only when
    `whoami` says root.
- No source change. All 43 bundles' DSP (C++) and UI (C) were run through their Makefiles with clang -fsyntax-only
  against libc++, musl and the repository's lv2/cairo/X11 headers, and ld.bfd for the images: no errors (warnings:
  VLAs, unused fields, -fstrength-reduce ignored by clang).
- Audio is routed by the host; there are no standalone programs.

## Add-on

files/org.fenriros.lv2.GxPlugins.metainfo.xml extends ardour9, carla, lmms, org.audacityteam.Audacity,
org.audacityteam.Audacity3 and org.zrythm.Zrythm.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
