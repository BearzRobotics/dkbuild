# libpsl

Imported from Chimera Linux cports: main/libpsl/template.py (cports is BSD-2-Clause, Copyright (c) Chimera Linux
contributors). Needed by curl (the Public Suffix List: no cookies for a whole domain such as co.uk). International names
through libidn2, not ICU.

## History (newest first)

- 0.23.3 r7 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`) name python3 after
  install, followed by a check that none is left. FenrirOS installs python3 only, and dktest on the test machine found
  /usr/bin/psl-make-dafsa with "no python on PATH". Not built.
- r2: static libraries too (in libpsl-static), for fully static programs on musl.
