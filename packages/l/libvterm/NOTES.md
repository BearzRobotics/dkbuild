# libvterm

Paul Evans' libvterm: a C99 library that implements a VT220/xterm/ECMA-48 terminal emulator in memory (no display
of its own), used by programs that embed a terminal. Also installs three small programs: `unterm`, `vterm-ctrl`,
`vterm-dump`.

Written as a dependency of moony-lv2: its bundled d2tk toolkit asks for `vterm` at configure time
(`dependency('vterm')`, not optional; d2tk's terminal widget). mephisto-lv2 (docs/audio-plugins.md, batch 30) needs
it too. Neovim carries its own copy in its source tree and does not use this package.

## Source

0.3.3 (2023-08-03) is the newest release on Launchpad (https://launchpad.net/libvterm/+download, read 2027-01-02); the
tarball is upstream's release tarball.

## Licence

MIT (LICENSE, Paul Evans 2008).

## Build choices

- Plain Makefile driven through libtool: shared `libvterm.so.0` and static `libvterm.a` both (the `-static`
  subpackage). The `.la` file is removed.
- The Makefile appends `-Wall -Iinclude -std=c99 -Wpedantic` to our CFLAGS; no CPU flags.
- `make test` runs the perl harness over t/*.test (all passed in a host build with clang on 2027-01-02, not a dkbuild
  build).
- `DESTDIR` must be an absolute path for libtool's install mode.
- No upstream source is changed.

## History (newest first)

- 0.3.3 r1 (2027-01-02, the user: every plugin for the audio apps; a dependency of moony-lv2): written. Not built.
