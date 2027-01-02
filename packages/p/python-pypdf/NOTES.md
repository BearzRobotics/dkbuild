# python-pypdf

pypdf: a pure-Python PDF library. Lute imports PDF books' text with it. flit. The optional extras (cryptography for encrypted PDFs, Pillow for images, brotli, fonttools) are not hard dependencies and are picked up when installed (python-cryptography and python-pillow are in the tree; not made rundeps to keep the library small). Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 7.4.2 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
