# mecab-ipadic

IPAdic 2.7.0-20070801: the classic default dictionary for MeCab, compiled to UTF-8 (upstream's sources are EUC-JP;
`--with-charset=utf8`) into /usr/lib/mecab/dic/ipadic, the directory mecab's /etc/mecabrc names. About 51 MB
installed (sys.dic is 49 MB). This is what Debian calls mecab-ipadic-utf8, and what natto-py (Lute), LWT and
mecab-python3 expect by default. Version written 2.7.0.20070801 (apk has no plain `-date` suffix).

Licence: NAIST-2003 (COPYING: NAIST's permissive terms plus the ICOT Free Software terms for entries from ICOT's
dictionary; free redistribution, modified or not, with the notices). Debian ships it in main.

Source: like mecab, upstream's file is on Google Drive with no stable URL; Debian's orig tarball
(mecab-ipadic_2.7.0-20070801+main.orig.tar.gz) has the sha256 Homebrew records for upstream's
mecab-ipadic-2.7.0-20070801.tar.gz (Homebrew downloads it from Debian too).

No source changes. Its configure does not use config.sub. The install checks the dictionary's charset and parses a
sentence with the mecab in the build root.

## Other dictionaries (not packaged)

- mecab-ipadic-neologd: IPAdic plus new words crawled from the web (Apache-2.0 for its additions). No releases,
  only a git repository updated by snapshot, and its build script downloads IPAdic itself; installed it is
  several hundred MB to GB. Snapshot-only: not written.
- UniDic (unidic-cwj, NINJAL; GPL-2.0 OR LGPL-2.1 OR BSD-3-Clause): the modern research dictionary, better
  segmentation for contemporary Japanese but a different feature layout than IPAdic (Lute's parser reads IPAdic's
  reading field). unidic-cwj-3.1.1.zip is 551 MB to download (unidic-cwj-202302.zip 604 MB) and over 1 GB
  installed. unidic-lite (PyPI, UniDic 2.1.2) is 47 MB compressed. Not written; a maintainer's decision if wanted.

## History (newest first)

- 2.7.0.20070801 r1 (2027-01-02, the maintainer: MeCab for Japanese in Lute): written. Not built.
