# python-serpent

Serpent serializes Python object trees (numbers, strings, bytes as base64, lists, dicts, sets, class instances as
dicts) to Python literal text, and reads them back with `ast.literal_eval`, so loading data from elsewhere runs no
code. Pyro5's default serializer; a single module, `serpent`.

- Version: 1.43, the newest release on PyPI; its sdist is used (setuptools, setup.py).
- Tests: upstream's suite (tests/, unittest classes run by pytest) runs in check; it uses attrs and pytz
  (test-requirements.txt). Tried on the build host (2027-01-02, not a package build) with no network: 80 passed,
  2 skipped.
- The sdist also carries the Java and .NET implementations (java/, dotnet/): not built, not installed.
- Licence: MIT (LICENSE).

## History (newest first)

- 1.43 r1 (2027-01-02, the user: every plugin for the audio apps): written for python-pyro5 (MusE's Python bridge).
  Not built.
