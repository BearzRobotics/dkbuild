# bspacr

Sven Jähnichen's B.Spacr, an April Fools' joke from 2021 (released 2021-03-31): an "LV2 sound effect plugin"
promising "a space-clear sound without any loss of audio signal information". Its run() copies the stereo input to the
output unchanged; the UI has one knob. One bundle, `/usr/lib/lv2/BSpacr.lv2`. Written because it is in
docs/audio-plugins.md's batch 14; whether a joke plugin belongs in the repository is the maintainer's call.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 14).

## Source

1.2.0 (2021-03-31) is its only tag and GitHub release (read 2027-01-02). GitHub's tag archive is the whole source: BWidgets is a copy in the repository at this tag.

## Licences

GPL-3.0 per LICENSE (the plugin's own sources carry no header); its BWidgets copy's headers say "version 3, or
(at your option) any later version", recorded as GPL-3.0-or-later; pugl ISC.

## Build choices

- BWidgets (the UI toolkit) and its pugl are copies inside the repository at this tag (no submodules), compiled into
  the UI library by upstream's makefile.
- The makefile appends to our CFLAGS/CXXFLAGS/LDFLAGS; no -march, -msse or -mavx anywhere, so our -march=x86-64 decides.
- fontconfig is used when pkg-config finds it (`-DPKG_HAVE_FONTCONFIG`), so it is a builddep.
- `make install` needs `PREFIX=/usr` again (the default is /usr/local), so not `%make_install`; `STRIP=true` where the
  makefile would strip.
- No upstream source is changed.
- The makefile has no .NOTPARALLEL and lists `clean` beside the two libraries in its default target, so under -j it
  deletes the bundle directory mid-build (seen on the host); built with `-j1`. It adds no CPU or optimisation flags.
- Checked by compiling against the repository's headers with clang/libc++ on the host (2027-01-02, not a dkbuild
  build): with the edits above the DSP and UI compiled and linked.
- AppStream add-on extends ardour9, carla, lmms, org.rncbc.qtractor, org.zrythm.Zrythm (Gjallar) and Audacity 4 and 3 (both load LV2
  effects).
- test.toml: ffmpeg's lv2 filter runs the plugin on a stereo sine; the same command on the host build gave -21.1 dB (the
  sine's own level: it passes audio through).

## History (newest first)

- 1.2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.

- 2027-01-02, the user: keep it (an April Fools plugin, said so in its summary).
