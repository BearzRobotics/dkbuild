# python-pretty-midi

pretty_midi: MIDI files as Python objects (instruments, notes, tempo, key and time signatures), piano rolls, chroma, and
synthesis through FluidSynth (`PrettyMIDI.fluidsynth()`, python-pyfluidsynth) or sine waves. Needed by vocalscope
(wip/: its MIDI export of transcribed notes).

- Version: 0.2.11.post0 is the newest release on PyPI (a re-upload of 0.2.11 with a packaging fix; upstream's tag is
  0.2.11). PyPI's sdist is used.
- The package carries TimGM6mb.sf2 (6 MB), the General MIDI SoundFont `fluidsynth()` uses when none is given. It is Tim
  Brechbill's TimGM6mb, under the GPL-2.0 (as Debian's timgm6mb-soundfont and MuseScore have it): hence
  `MIT AND GPL-2.0-only`. It is data, loaded at run time, not linked.
- importlib_resources (the backport) is replaced by the standard library's importlib.resources (sed in setup, checked
  with grep): only `files()` is used, in the standard library since Python 3.9.
- pyfluidsynth is an optional extra upstream; it is a rundep because `fluidsynth()` is what the SoundFont is there for.
- Upstream's tests (tests/, no fixture files) run in the check.

## History (newest first)

- 0.2.11.post0 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
