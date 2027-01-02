# python-openepub

openepub: a small EPUB reader from the Lute project (Unlicense, public domain), used to import EPUB books as texts. Pure Python, hatchling. Its metadata asks for xmltodict < 1; the tree has 1.1 (installed with --no-deps). xmltodict 1.0 changed little in `parse`, which is all openepub calls, but this is not verified. Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 0.0.9 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
