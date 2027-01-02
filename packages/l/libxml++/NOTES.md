# libxml++

libxml++ 5.x (pkg-config module `libxml++-5.0`): the C++ wrapper for libxml2, the generation without glibmm (it uses
only the C++ standard library). Written for performous, whose FindLibXML++.cmake takes 5.0 first, then 3.0, then 2.6.
The 2.6 API is packaged separately as libxml++2 (for libofx, built on glibmm2.4); the two install side by side
(different library names, include directories and pkg-config modules).

Source: the release tarball of the GitHub release 5.6.1 (the latest of the 5.x series, 2026-05-13); its sha256 is the
one upstream publishes beside it (`libxml++-5.6.1.tar.xz.sha256sum`). %meson builds shared and static.
Documentation off: it needs doxygen and xsltproc and mm-common's scripts. Tests on (`meson test`: small programs that
parse and write XML, no network).

## History (newest first)

- 5.6.1 r1 (2027-01-01, the user: voice/singing apps): written for performous. Not built.
