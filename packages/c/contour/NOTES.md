# contour

A modern, GPU-accelerated terminal emulator (Qt6) and the reference implementation of the Unicode core and
grapheme-clustering modes that terminal-comparison measures. Added 2026-12-05 (the user: terminal-comparison measures it,
and dkconsole is compared with it).

The project fetches its third-party libraries with CPM; here CONTOUR_USE_CPM=OFF and they are packages: libunicode,
boxed-cpp, reflection-cpp, ms-gsl (new), yaml-cpp, freetype, harfbuzz, fontconfig, cairo, libssh2, openssl. core-cpp is
vendored in the tarball. Off: utempter (not packaged: no utmp records), systemd (dinit), the benchmark tool (needs
termbench-pro), the tests (Catch2).

Contour is built against private Qt headers (QRhi, QWaylandWindow for blur/shadow) and must run against the Qt minor
release it was built with: when qt6-qtbase changes its minor version, rebuild it (the world does, as it builds against
qt6).

## History (newest first)

- 0.8.0.9335 r2 (2026-12-28): CONTOUR_PACKAGE_TERMINFO=OFF. Its own terminfo entry was installed as
  /usr/share/terminfo/c/contour, which ncurses 6.6 ships too, so apk refused to install contour on the test machine
  ("trying to overwrite usr/share/terminfo/c/contour owned by ncurses"). The entry ncurses carries is the one used. Not built.
- 0.8.0.9335 r1 (2026-12-05): new recipe.
