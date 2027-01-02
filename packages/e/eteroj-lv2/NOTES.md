# eteroj-lv2

Hanspeter Portner's (Open Music Kontrollers) Eteroj: five LV2 plugins that bring Open Sound Control into a plugin
graph. IO sends and receives OSC over UDP, TCP (IPv4/6) or a serial line; (De)Cloak packs MIDI into OSC and back;
(Un)Pack packs OSC into MIDI and back; Ninja packs LV2 atoms into OSC and back; Query reads an OSC server's
introspection (JSON, parsed with jsmn). No custom UIs (hosts show their generic controls). One bundle, `/usr/lib/lv2/eteroj.lv2`.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.10.0 (2021-04-14) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`).

The bundled headers (jsmn, netatom.lv2, osc.lv2, props.lv2, varchunk) are in the tarball (git subtree); no
subprojects here.

## Network

Only the IO plugin uses the network, and only once a user adds it to a graph: it connects to the URL in its state,
`osc.udp://localhost:9090` by default (eteroj.ttl), which the user changes in the host. Nothing listens or connects when
the package is installed.

## Licences

- Eteroj, netatom, osc, props, varchunk: Artistic-2.0 (COPYING).
- jsmn: MIT (jsmn/LICENSE, installed as jsmn.LICENSE).
- netatom.lv2/endian.h: public domain (its header).

## Build choices

- meson; the bundle goes to `$libdir/lv2` (`/usr/lib/lv2`; the install step checks it).
- CPU flags: meson.build adds `-ffast-math` (kept: upstream's choice for the OSC/MIDI code); no -march, no
  intrinsics.
- musl, two seds:
  - props.lv2/props.h calls `basename()` without `<libgen.h>`; the include is added (as sherlock-lv2).
  - eteroj_io.c assigns the GNU `strerror_r()`'s `char *` result; musl has only the POSIX `int strerror_r()`, so clang
    16+ stops on the int-to-pointer conversion. The code also kept a pointer into a local buffer after its block.
    `strerror()` (a static string, thread-safe in musl) replaces it.
- check: upstream's meson tests (`lv2_validate`, and `lv2lint -Ewarn` on the build directory), with
  `LV2_PATH=/usr/lib/lv2` so that lv2lint finds the specification bundles.
- Compiled on the host with clang against the repository's -devel packages (2027-01-02, not a dkbuild build): it
  builds with the two seds, both meson tests pass.
- test.toml: lv2lint on four installed plugins; not IO, which opens a socket when it starts.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor and org.zrythm.Zrythm (Gjallar); not Audacity
  (no audio ports).

## History (newest first)

- 0.10.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
