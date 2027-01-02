# python-qdarkstyle

QDarkStyle: a dark (and a light) style sheet for Qt applications, with its icons, loaded through qtpy so it works
with PyQt5, PyQt6, PySide2 and PySide6 (`app.setStyleSheet(qdarkstyle.load_stylesheet_pyqt5())`, or
`load_stylesheet(qt_api=...)`). Written for VoiceLab (packages/v/voicelab), which styles its window with it.

- Version: 3.2.3, the newest release on PyPI (2023); its sdist is used (setuptools). VoiceLab pinned 2.8.1; 3.x keeps
  the `load_stylesheet_pyqt5()` call VoiceLab makes (checked in qdarkstyle/__init__.py).
- The compiled style sheets (`dark/darkstyle.qss`, `light/lightstyle.qss`) and their Qt resource modules are in the
  sdist: nothing is regenerated at build time.
- rundeps: qtpy only. No Qt binding: the program picks it (VoiceLab depends on python-pyqt5), as with python-qtpy.
- Console scripts: `qdarkstyle` (prints versions and the binding found), `qdarkstyle.example` (a demo window, needs
  a binding) and `qdarkstyle.utils` (rebuilds the style sheets from SCSS; needs qtsass, not packaged: a developer
  tool).
- No check: the one test module (test/test_sass_compiler.py) needs qtsass.
- Licence: MIT for the code, CC-BY-4.0 for the images (LICENSE.rst has both).

## History (newest first)

- 3.2.3 r1 (2027-01-02, the maintainer: try voicelab with the pins relaxed): written, for VoiceLab. Not built.
