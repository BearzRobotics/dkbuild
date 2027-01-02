# python-mido

Mido: MIDI messages, ports and Standard MIDI Files for Python. Needed by warmuppy (it writes the exercise as a MIDI
file with mido and plays it through fluidsynth).

Built from the PyPI sdist offline with pip (`--no-build-isolation`); the sdist carries PKG-INFO, so setuptools-scm
finds the version. Only the file and message parts are used by warmuppy; live MIDI ports need a backend
(python-rtmidi, the default, or pygame's), which is not a run dependency: mido imports the backend only when a port
is opened. python-rtmidi is not in the tree.

The tests run from the source tree; they need no MIDI hardware (the port tests use mido's own virtual ports).

## History (newest first)

- 1.3.3 r1 (2027-01-01, the user: voice/singing apps, for warmuppy): written. Not built.
