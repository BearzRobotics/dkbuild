# patchmatrix

Hanspeter Portner's (Open Music Kontrollers) PatchMatrix: a JACK patchbay that draws clients as boxes on a canvas
(like a flow patchbay) and the ports between two clients as a matrix. From its menu it starts embedded mixer
(`patchmatrix_mixer`, 1 to 8 channels, automatable over JACK MIDI/OSC) and monitor (`patchmatrix_monitor`) clients.
OpenGL UI (nuklear/pugl). Under PipeWire it runs through PipeWire's libjack and shows the PipeWire graph.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.26.0 (2021-07-15) is the newest tag (`git ls-remote`, 2027-01-02; master and a `d2tk` branch have later commits, not
released). The tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to
git.ventosus.ch; upstream signs these archives in `refs/notes/signatures/tar.gz`).

jackey, osc.lv2, varchunk and `subprojects/nk_pugl` 0.1.179 are in the tarball (git subtree), so there is one source.

## Default audio (the audio brief)

PatchMatrix connects nothing by itself: `jack_connect`/`jack_disconnect` are called only from the UI, when the user
clicks a matrix cell or a client's grab handle (patchmatrix_nk.c). The mixer and monitor clients it spawns open their
own ports and connect nothing either. No `system:playback_N`/`system:capture_N` names in the source; the only
physical-port test (`JackPortIsPhysical`) decides whether a device is drawn as separate input and output boxes. It
opens its JACK client with `JackNoStartServer`: it never starts a jackd, and under PipeWire needs none.

## Licences

- PatchMatrix, osc.lv2, varchunk: Artistic-2.0 (COPYING).
- jackey.h (David Robillard) and pugl: ISC (pugl's COPYING is installed as pugl.COPYING; jackey's notice is in the
  header only).
- nuklear.h: MIT or Unlicense.
- Cousine-Regular.ttf in /usr/share/patchmatrix: SIL OFL 1.1 (the font's own name table; files/Cousine-OFL.txt is
  installed, the tarball has no licence text for it).

## Build choices

- meson; the desktop file, a 256x256 icon, three man pages and the UI's images/font in /usr/share/patchmatrix come
  from meson.build.
- `pipewire-devel` provides jack.pc and the JACK headers, so `JACK_HAS_METADATA_API` is defined (pretty names and
  client UUIDs through the metadata API).
- CPU flags: meson.build adds `-ffast-math` (kept: upstream's choice, UI and mixer gain maths); no -march, no
  intrinsics.
- musl: `pthread_t pid = vfork();` (twice, patchmatrix_db.c) becomes `pid_t`; musl's pthread_t is a pointer, so clang
  16+ stops on the conversion. The spawned programs are found on PATH (`execvp("patchmatrix_mixer", …)`), where they
  are installed.
- No test suite upstream: `!check`.
- Desktop search words added (patchbay, connections, routing, audio, midi, jack, pipewire, matrix, mixer).
- Compiled on the host with clang against the repository's -devel packages (2027-01-02, not a dkbuild build): it
  builds with the sed; `-h` of all three programs works with no display and no JACK server.

## History (newest first)

- 0.26.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
