# qrcodegen

Project Nayuki's QR Code generator library, the C and C++ versions (MIT). Written for performous, which draws a QR
code of its web server's address with the C++ library (pkg-config module `qrcodegencpp`, header `<qrcodegen.hpp>`).

Upstream has no release tarball and no install: the tag archive (v1.8.0, the latest tag; its sha256 is the one
performous's FindQrCodeGen.cmake pins and, performous says, Debian's orig tarball's) holds the library in several
languages with makefiles that build static archives and demos only. The recipe builds what Debian ships as
libqrcodegen1 / libqrcodegencpp1 and their -dev packages:

- `libqrcodegen.so.1` and `libqrcodegencpp.so.1` (soname 1, as Debian), plus the static archives;
- headers in `/usr/include/qrcodegen/qrcodegen.h` and `/usr/include/qrcodegencpp/qrcodegen.hpp`;
- pkg-config `qrcodegen.pc` and `qrcodegencpp.pc` (written by the recipe; upstream has none) whose Cflags name those
  directories, so `#include <qrcodegen.hpp>` works as in performous.

Not packaged: the Python, Java, Rust and TypeScript versions (other ecosystems; nothing here needs them).
The licence text is in the README (Readme.markdown), installed as the licence file.

Check: the C library's unit tests (`qrcodegen-test`, compiled with -DQRCODEGEN_TEST as upstream's makefile does) and
the C and C++ demos linked against the built archives.

## History (newest first)

- 1.8.0 r1 (2027-01-01, the user: voice/singing apps): written for performous. Not built.
