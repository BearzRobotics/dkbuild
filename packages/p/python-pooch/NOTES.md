# python-pooch

Pooch: downloads data files by URL and hash into a per-user cache (`pooch.retrieve`, `pooch.create`), used by
scientific packages for their example data. librosa uses it for `librosa.ex()` / `librosa.example()`; nothing is
downloaded unless a program asks for an example file.

- Version: 1.9.0, the newest release on PyPI; its sdist is used (setuptools + setuptools-scm).
- Optional extras tqdm (progress bars), paramiko (SFTP) and xxhash (xxh checksums) are in rundeps: all three are
  packaged, and pooch imports them only when used.
- Tests: the offline part runs in check (`-m 'not network'`), without the Zenodo API tests and the FTP test, which
  need the pytest-httpserver and pytest-localftpserver plugins (not packaged).
- Tried on the build host (2027-01-02, not a package build), in a network namespace with no network: that selection
  passed (50 passed, 12 skipped).
- Licence: BSD-3-Clause.

## History (newest first)

- 1.9.0 r1 (2027-01-02, the maintainer: an LLVM 22 for llvmlite): written for python-librosa. Not built.
