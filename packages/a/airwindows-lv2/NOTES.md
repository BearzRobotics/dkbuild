# airwindows-lv2

Chris Johnson's Airwindows effects (consoles such as Console7/Console8/PurestConsole, tape (ToTape6, IronOxide),
saturation and clipping, amps, EQs and filters, reverbs (Galactic, kPlate, MatrixVerb), dither and utilities) ported
to LV2 C by Hannes Braun. 40.0 has 187 plugins in one bundle, `/usr/lib/lv2/Airwindows.lv2` (a `.so` and a `.ttl`
per plugin and one `manifest.ttl`). No custom UIs: hosts show their generic controls.

Upstream Airwindows (github.com/airwindows/airwindows, MIT) is VST/AU code published as a rolling repository with no
releases or tags, so it is not packaged itself (AGENTS.md rule 6); this port has version tags. The project moved
from GitHub (hannesbraun/airwindows-lv2, tags up to v34.0) to SourceHut (git.sr.ht/~hannes/airwindows-lv2); v40.0
(2026-08-28) is the newest tag there (refs pages 1 and 2 read on 2027-01-01). The tarball is SourceHut's archive of
the tag.

## Licence

MIT (LICENSE: Chris Johnson 2018, Hannes Braun 2022-2025). Every plugin's .ttl says `doap:license` MIT; the only other
attribution in the C sources is Console6's encode/decode "courtesy of torridgristle under the MIT license".

## Build choices

- meson (the Makefile is a convenience wrapper that calls muon; build.zig is for upstream's cross-built release
  archives): plain C99, depends only on lv2 and libm. `-Dlv2dir=/usr/lib/lv2`, as mda-lv2.
- CPU flags: none added by the build (meson.build sets only `optimization=3` as a default option, no -march, -msse or
  -ffast-math; no intrinsics in the sources), so our -march=x86-64 decides.
- No upstream source is changed.
- No test suite (validate.sh is upstream's manual lv2lint run): `!check`.
- The install step checks that manifest.ttl lists at least 180 `a lv2:Plugin` entries and that as many .so files
  exist (187 in 40.0; the margin allows a later version to drop a few without editing the check).
- An AppStream add-on (files/org.fenriros.lv2.Airwindows.metainfo.xml) extends `ardour9`, `carla`, `lmms` (which
  loads LV2 through its Carla instruments) and `org.audacityteam.Audacity`. Not EasyEffects: it loads only its own
  effects, not arbitrary LV2 plugins.

## History (newest first)

- 40.0 r1 (2027-01-01, the user: Ardour plugins): written. Not built.
