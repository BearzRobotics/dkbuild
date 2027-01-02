# python-natto-py

natto-py: a cffi (ABI mode) binding for MeCab, the Japanese morphological analyser. It loads libmecab when a MeCab object is made (found with mecab-config or the MECAB_PATH variable), not when imported. Lute imports it unconditionally (lute/parse/mecab_parser.py) and offers its Japanese parser only when MeCab can be started. MeCab is the `mecab` recipe (0.996) and a rundep: natto-py dlopens libmecab, so the scan cannot see it. A dictionary is not a rundep here (any MeCab dictionary works); lute-v3 depends on mecab-ipadic.

Source change: natto-py runs `mecab-config --libs-only-L` and loads `libmecab.so` from that directory, the development link that mecab-devel holds. The sed makes it load `libmecab.so.2`, the soname (mecab-libs), so the binding works without the -devel package. Checked outside the build against MeCab 0.996 and IPAdic compiled in a scratch directory: natto-py parsed 東京に行きます into 東京/に/行き/ます, and Lute's own node format worked. Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 1.0.1 r1 (2027-01-02, the maintainer: MeCab for Japanese in Lute): mecab rundep; loads libmecab.so.2 instead of the -devel link (not built yet, so no release bump). Not built.
- 1.0.1 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
