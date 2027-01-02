# python-qtpy

QtPy (Spyder project): one import path (`from qtpy.QtWidgets import ...`) over PyQt5, PyQt6, PySide2 and PySide6,
chosen by the QT_API environment variable or the first binding installed. Written for RaySession and Patchance, which
set QT_API to the binding they were built for (PyQt6 here). Licence: MIT. Source: the 2.5.0 sdist from PyPI, the
latest release (needs Python 3.11 or later).

- No binding in rundeps: the program that uses qtpy depends on the binding it wants (python-pyqt6 for RaySession and
  Patchance), as other distributions do.
- `packaging` is its one dependency (version comparisons).

## History (newest first)

- 2.5.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, for RaySession and Patchance. Not built.
