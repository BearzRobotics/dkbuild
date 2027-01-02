# mecab

MeCab (Taku Kudo, NTT): the Japanese morphological analyser. It splits Japanese text (written without spaces) into
words and gives each one's part of speech, base form and reading. Lute (through python-natto-py) and LWT use it
for Japanese. Packages: `mecab` (the `mecab` command, `mecab-config`, the dictionary tools in /usr/libexec/mecab,
/etc/mecabrc), `mecab-libs` (libmecab.so.2), `mecab-devel`, `mecab-static`, `mecab-doc` (the HTML manual, in
Japanese). Licence: the user's choice of GPL-2.0, LGPL-2.1 or BSD-3-Clause (COPYING; the GPL and LGPL files are
those versions, with no "or later").

MeCab needs a dictionary to do anything: mecab-ipadic (UTF-8). /etc/mecabrc is upstream's, naming
/usr/lib/mecab/dic/ipadic (`$(mecab-config --dicdir)/ipadic`, where mecab-ipadic installs). mecab does not depend
on mecab-ipadic: mecab-ipadic is built with mecab, so the dependency would go in a circle. Programs that need
Japanese parsing depend on mecab-ipadic, which brings mecab.

## Source

0.996 (2013-02-18) is the last release. Upstream (taku910.github.io/mecab; git at github.com/taku910/mecab, no
tags, a few later commits) published the tarball on Google Drive. The old direct link
(drive.google.com/uc?export=download&id=0B4y35FiV1wh7cENtOXlicTFaRUE) answers 404 today (Drive now wants a
resource key for old files), so no stable upstream URL exists. The recipe uses Debian's orig tarball: its sha256
(e073325783135b72e666145c781bb48fada583d5224fb2490fb6c1403ba69c59) is the one Homebrew and others record for
upstream's mecab-0.996.tar.gz, and Homebrew downloads it from Debian for the same reason. Not compared byte for
byte with the Drive file (which cannot be downloaded).

## Changes to the source (seds in setup, each checked)

- `register` dropped from src/darts.h, src/char_property.h and src/viterbi.cpp: C++17 removed it and clang
  makes it an error.
- `std::binary_function` base removed from a comparator in src/dictionary.cpp (removed in C++17; libc++ no
  longer has it).
- configure.in: no `-lstdc++` (clang++ links libc++); our CFLAGS/CXXFLAGS kept after upstream's `-O3 -Wall`,
  which replaced them.
- autoreconf: the 2011 config.sub does not know musl.

Debian's patches (mecabrc and mecab-config paths for its /var/lib dictionary layout, a man page whatis entry, a
typo, a tracking script in the HTML docs, its Python wrapper) are for Debian's layout or cosmetic: not applied.
Left alone: a warning in src/dictionary_rewriter.cpp ("unknown meta char: " + *p adds a char to a pointer) only
garbles one error message.

Tried outside the build (clang, libc++, musl, in a scratch directory): with these changes it compiles, `make check`
passes (run-dics, run-eval, run-cost-train), and with IPAdic compiled to UTF-8 it parses すもももももももものうち
and 東京に行きます correctly.

## History (newest first)

- 0.996 r1 (2027-01-02, the maintainer: MeCab for Japanese in Lute): written. Not built.
