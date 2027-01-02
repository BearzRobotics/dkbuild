# cpp-httplib

yhirose's single-header C++11 HTTP/HTTPS server and client. Written for performous (its web server: the song list and
the playlist on a phone; performous finds it with `find_package(httplib CONFIG)`).

Header-only, as upstream installs it by default and as Arch and Alpine ship it: `/usr/include/httplib.h` and the CMake
config `/usr/lib/cmake/httplib/` (target `httplib::httplib`). There is no compiled library (HTTPLIB_COMPILE would split
the header with a Python script into a library; Debian ships that), so there is no -static either. No pkg-config file is
installed upstream.

Features: OpenSSL (HTTPS), zlib, brotli and zstd, all required at configure time. The CMake config records them, so a
program that uses `httplib::httplib` needs openssl-devel, zlib-ng-compat-devel, brotli-devel and zstd-devel in its
builddeps as well.

`CPPHTTPLIB_USE_NON_BLOCKING_GETADDRINFO` (upstream default ON) uses glibc's getaddrinfo_a only under `__GLIBC__`; on
musl the header falls back to the plain getaddrinfo, so the option is left as it is. Upstream's install rule puts the
licence in `/usr/share/licenses/httplib/LICENSE` (its CMake project name) and the README in `/usr/share/doc/httplib`.
The config's version file is SameMinorVersion: `find_package(httplib 0.73)` accepts 0.73.x only.

Tests: off (`!check`): the suite needs the network (it talks to httpbin.org and other hosts).

## History (newest first)

- 0.73.0 r1 (2027-01-01, the user: voice/singing apps): written for performous. Not built.
