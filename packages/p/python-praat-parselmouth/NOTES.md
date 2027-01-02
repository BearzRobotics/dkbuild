# python-praat-parselmouth

Parselmouth: Praat (the phonetics program) as a Python library, `import parselmouth`. Needed by dream-voicetraining
(pitch, formants, jitter, shimmer, harmonicity).

The PyPI sdist is complete: it carries the Praat sources (`praat/`, which themselves include Praat's own copies of
FLAC, mp3, eSpeak, GSL and others, as Praat always does), fmt 7.1.3 (`extern/fmt`, the git submodule) and Parselmouth's
own copy of pybind11 (`pybind11/`, a fork of 2.6.2 with backports; not a submodule, it lives in Parselmouth's tree).
Everything is compiled into the one extension module; nothing is downloaded.

Why the bundled copies are kept:
- pybind11: Parselmouth's copy is a maintained fork (backports for newer Pythons and compilers, last changed
  2026-11); the sources are written against it. pybind11 3.x (python-pybind11) changes API that Parselmouth's sources
  use. PyPI has 0.4.7 wheels for CPython 3.10-3.14; we have Python 3.15, which upstream has not built for yet: if the
  build breaks in pybind11 headers on a 3.15 API change, that is where to look.
- fmt: Praat's sources are written for fmt 7; the system fmt is 12.

Build: setup.py uses scikit-build (`from skbuild import setup`, `cmake_install_dir="src"`). scikit-build 1.0 is a
wrapper over scikit-build-core's setuptools plugin, which supports these arguments. pyproject.toml also asks for the
PyPI `cmake` distribution; without build isolation pip does not check build requirements, and the system cmake is used.

The test suite needs pytest<8, pytest-lazy-fixture and tgt (not packaged): `!check`.

## History (newest first)

- 0.4.7 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
