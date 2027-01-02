# python-natto-py

natto-py: a cffi (ABI mode) binding for MeCab, the Japanese morphological analyser. It loads libmecab when a MeCab object is made (found with mecab-config or the MECAB_PATH variable), not when imported. Lute imports it unconditionally (lute/parse/mecab_parser.py) and offers its Japanese parser only when MeCab can be started. MeCab itself is NOT in the tree: upstream (github.com/taku910/mecab) has no release tags, and its last release tarball (0.996, 2013) was published on Google Drive; packaging it (and a dictionary such as IPAdic) needs the maintainer's decision. Until then natto-py is installed but Japanese parsing in Lute is unavailable. Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 1.0.1 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
