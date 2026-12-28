# imath

Imported from Chimera Linux cports: main/imath/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.

## History (newest first)

- 3.2.3 r4 (2026-12-28): imath-python takes the PyImath development links (/usr/lib/libPyImath.so,
  libPyImath_Python3_15-3_2.so) as well as the libraries they lead to. In imath-devel they led nowhere unless
  imath-python was installed too (dktest on the test machine), and imath-devel should not need python and numpy. Not
  built.
- r3 (2026-12-25, the user: build the parts that were left out): PyImath and PyImathNumpy (Boost.Python; boost ships
  libboost_python315), in imath-python.
