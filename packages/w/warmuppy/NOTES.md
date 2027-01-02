# warmuppy

Warmuppy: a vocal warm-up helper (Qt 6, PySide6). It plays a short exercise (a scale or pattern) on a chosen MIDI
instrument, then moves it up or down by a step, so you sing along through your range; exercises, tempo, note
length and step are configurable. It writes the exercise as a MIDI file with mido, renders it to WAV with the
`fluidsynth` command and plays that with pygame's mixer.

## Changes

- setup.py: uic and rcc are taken from /usr/lib/qt6/libexec (qt6-qtbase) instead of PySide6's bundled Qt, which
  only the PyPI wheels have. The build checks that the generated modules exist, as upstream's build step does not
  fail when the tools are missing.
- The player's soundfont, /usr/share/soundfonts/default.sf2, is soundfont-fluid's link to FluidR3 GM (r2, a run
  dependency), so upstream's path is used unchanged (the first draft replaced it, when no package shipped the link).
- A desktop entry of our own (files/warmuppy.desktop): upstream has none (its README only says to run
  `python -m warmuppy`). The icon is upstream's resources/icon.svg.

## Default audio output (2027-01-01, the user: apps use the system default in and out)

Upstream already uses it: `fluidsynth -F` renders to a WAV file (no audio device), and pygame's mixer (SDL 2
through sdl2-compat on SDL 3) plays it on SDL's default device, which is PipeWire's (or PulseAudio's) default sink.
Warmuppy records nothing. Nothing changed.

## Unsure

- The code calls `exec_()` (QApplication, QDialog). PySide6 kept `exec_` as a deprecated alias of `exec`; whether
  6.12 still has it was not checked. If Warmuppy fails with AttributeError on `exec_`, sed `exec_(` to `exec(`.
- Upstream's requirements pin PySide6 6.9.1 and pygame 2.6.1; the tree has 6.12.0 and 2.6.1.

## Add-on content (2027-01-01)

No separately released content: the exercises are built in and editable in the program. Sound comes from
soundfont-fluid.

## History (newest first)

- 0.4 r1 (2027-01-01, the user: voice/singing apps): written, with python-mido. Not built.
