# pyside6

Needed by freecad. PySide6 and shiboken6 from one source (pyside-setup).

## History (newest first)

- 6.12.0 r4 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`) name python3 after
  install, followed by a check that none is left. FenrirOS installs python3 only, and dktest on the test machine found
  /usr/bin/pyside_tool.py, shiboken_tool.py and qtpy2cpp_lib/tests/baseline/basic_test.py with "no python on PATH". Not
  built.
