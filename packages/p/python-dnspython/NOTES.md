# python-dnspython

dnspython from PyPI.

- 2.7.0 was kept as the last release built with hatchling: 2.8 and newer
  build with uv_build, which needs uv (Rust); the tree has neither.
- 2026-12-25: 2.7.0 -> 2.9.2 (upstream minor release; the pre-rebuild update
  batch), and the world stopped at "Cannot import build backend 'uv_build'".
- 2026-12-30: 2.9.2 is installed from PyPI's pure-Python wheel
  (`dnspython-2.9.2-py3-none-any.whl`, a second source, not unpacked), as
  python-narwhals, python-bidict and python-libpass are; the wheel holds the
  same Python files. The sdist stays the first source, for the licence file.
  hatchling and SETUPTOOLS_SCM_PRETEND_VERSION are no longer needed. Not
  built.
