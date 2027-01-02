# python-pyqtgraph

Plots, spectrograms and image views for Qt in pure Python. Needed by dream-voicetraining.

- Source: the GitHub release tag, because PyPI has only the wheel for 0.14.0 (no sdist).
- Qt binding: pyqtgraph picks whichever of PySide6, PyQt6 or PyQt5 is installed (or `PYQTGRAPH_QT_LIB`), so it does
  not depend on one; the app that uses it names its binding (dream-voicetraining: pyside6). Upstream's own metadata
  does the same.
- colorama is in rundeps because upstream lists it in install_requires (pyqtgraph/util/cprint.py imports it); Arch's
  AUR package for dream-voicetraining notes a start-up crash without it.
- Tests: need pytest-qt and a display: `!check`.

## History (newest first)

- 0.14.0 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
