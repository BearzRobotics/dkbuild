# setools

SETools 4.7.1: policy analysis tools for SELinux (seinfo, sesearch, sediff, apol, sechecker ...) and the Python library `setools` that selinux-python's sepolicy and audit2why use. Python with a Cython extension (setuptools build backend), linking libselinux and libsepol. The graphical tool (apol) needs PyQt6: it and its module are in setools-gui. Not built (queued, wip/queue): expect first-build fixes.

- 2026-12-30: r3, the subpackage setools-gui (`/usr/bin/apol` and the `setoolsgui` module, depending on
  python-pyqt6). dktest's new modules check found `import setoolsgui` failing ("No module named 'PyQt6'"): the
  module and apol were in setools with nothing bringing PyQt6. Making PyQt6 a dependency of setools itself would
  pull Qt into every system with the SELinux tools (sepolicy and audit2why use the setools library), so the GUI is
  its own package. Not built.
