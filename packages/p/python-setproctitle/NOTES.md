# python-setproctitle

Sets the process title (`ps`, system monitors). Used by dream-voicetraining (optional there: it falls back to prctl).

Imported from Chimera Linux cports (main/python-setproctitle/template.py; cports is BSD-2-Clause, Copyright (c) Chimera
Linux contributors).

## History (newest first)

- 1.3.8 r2 (2027-01-01, the user: voice/singing apps): the install script now builds and installs the module
  (`pip install ... --root "$pkgdir"`, as the other python-* recipes), followed by a check that the extension is
  there. r1 installed only the licence file: the import from cports kept the licence line but not cports' implicit
  python_pep517 build, so python-setproctitle-1.3.8-r1.apk holds nothing but /usr/share/licenses. Not built.
