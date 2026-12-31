# qgpgme

Imported from Chimera Linux cports: main/qgpgme/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

- 2026-12-25: 2.0.0 -> 2.2.0 (upstream minor release; the pre-rebuild update batch). Not built.
- 2026-12-31: builddeps qt5-qtbase-devel. 2.2.0 builds the Qt 5 binding as well as the Qt 6 one by default
  (BUILD_WITH_QT5 and BUILD_WITH_QT6 are both ON, and each Qt is REQUIRED), and the world's configure stopped at
  "REQUIRED packages have not been found: Qt5". 2.0.0 shipped only libqgpgmeqt6. The tree has Qt 5, so both are
  built (libqgpgme with the QGpgme CMake package, libqgpgmeqt6 with QGpgmeQt6, side by side as upstream installs
  them) rather than turning Qt 5 off. Not built.
