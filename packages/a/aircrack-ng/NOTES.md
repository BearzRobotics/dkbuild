# aircrack-ng

WiFi security auditing (capture, WEP/WPA cracking, injection).

## History (newest first)

- 1.7 r5 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`) name
  python3 after install, followed by a check that none is left. FenrirOS installs python3 only, and dktest on the test
  machine found /usr/bin/versuck-ng with "no python on PATH". Not built.
- r4 (2026-12-17): scripts/airdrop-ng/setup.py imports distutils, which python 3.12 removed ("No module named 'distutils'"
  at the first `make`); it imports setuptools' setup instead (same call, same keyword arguments). python and
  python-setuptools are build dependencies: the base image's python 3.14 is no longer the one on PATH.
