# python-scikit-build

scikit-build "classic" (`from skbuild import setup`). Needed by python-praat-parselmouth, whose setup.py imports
`skbuild`. Since 1.0 it is a thin wrapper over scikit-build-core's setuptools plugin (`scikit-build-core[setuptools]`,
hence python-setuptools in rundeps); it adds the legacy CMake helper modules and the `setup()` wrapper.

## History (newest first)

- 1.0.1 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
