# plujain-ramp

Plujain Ramp (Houston4444, the author of RaySession): a mono rhythmic tremolo. Each period is a short fade in and a
long fade out, so the sound becomes musical pulses synced to the host's tempo and transport; at high speeds the
periods become pitched ("speed effect"). Two LV2 plugins in one bundle, `/usr/lib/lv2/plujain-ramp.lv2`:
Plujain-Ramp (`http://plujain/plugins/ramp`, for a DAW) and Plujain-Ramp Live (`http://plujain/plugins/ramp_live`,
with MIDI in/out to synchronise several instances, and a start-on-threshold mode). No GUI (hosts show the controls).
A plain Makefile.

## Source

Release v1.1.3 (2019-07-15, the latest tag; GitHub Houston4444/plujain-ramp). Nothing is downloaded at build time.

## Decisions

- **INSTALL_PATH=/usr/lib/lv2** on the install line (upstream's default is /usr/local/lib/lv2).
- **modgui**: upstream installs `modgui.ttl` but not the `ttl/modgui/` web GUI it names (for MOD devices); left as
  upstream, other hosts ignore the modgui statements.
- **CPU flags**: none upstream (`-ffast-math` only, kept).
- **Tests**: upstream has none (`!check`). test.toml runs both plugins over a sine in ffmpeg's lv2 filter (how
  loud the result is depends on the transport the host gives, which ffmpeg gives none of, so the test asks only that
  they ran).

## AppStream add-on (files/org.fenriros.lv2.PlujainRamp.metainfo.xml)

Extends the hosts that load LV2 effects: `ardour9`, `carla`, `lmms` (LMMS 1.2.2 through Carla),
`org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity`
and `org.audacityteam.Audacity3`.

## Checked without a build (2027-01-02)

`clang++ -fsyntax-only -march=x86-64 -fPIC` (clang 23, musl, libc++) of the three sources against lv2-devel's headers
from repo/: no errors (one harmless -Wabsolute-value warning). Both object files' `map_mem_uris` are static, so the
two definitions do not clash at link time. Not checked: linking, running.

## Licences

GPL-2.0 (COPYING, version 2; the sources carry no header and no "or later": GPL-2.0-only). The .ttl files say
`doap:license <GPL>`.

## History (newest first)

- 1.1.3 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
