# gtkmm2.4

gtkmm's 2.24 series: the C++ bindings for GTK 2 (API gtkmm-2.4 and gdkmm-2.4, on glibmm-2.4, pangomm-1.4, atkmm-1.6,
cairomm-1.0 and sigc++-2.0, which the tree has for gtkmm3.0). 2.24.5 (2017) is the last release of the series;
GTK 2 itself is finished (gtk+2 2.24.33). Licence: LGPL-2.1-or-later (COPYING; COPYING.tools, GPL, covers only the
build tools in tools/, not installed).

Written for jalv-select 1.3 (its release builds on gtkmm-2.4; its git head moved to gtkmm 3 in 2021, unreleased);
patchage 1.0.10 and ingen need it too (docs/audio-plugins.md).

## Decisions

- Autotools (this series has no meson). Shared and static libraries (`--enable-static`). libtool's .la files
  removed.
- `--disable-documentation`: the reference would be remade with doxygen (mm-common's doc tools); the tarball's HTML
  is for gtkmm.org.
- `make check` compiles the tests and demos (check_PROGRAMS, no TESTS): they need a display to run.
- Not checked: the build with clang/libc++ (the host has no gtk+2 or glibmm headers). Grep found no auto_ptr,
  std::unary_function/binary_function or bind1st (removed in C++17, which libc++ enforces); configure asks for
  C++11 (MM_AX_CXX_COMPILE_STDCXX_11, optional). glibmm 2.66 headers need C++11 or later; clang's default is C++17.
- upstream.toml pins it to the 2.24 series (gtkmm 3 and 4 are other APIs), like the other -2.4 bindings.

## History (newest first)

- 2.24.5 r1 (2027-01-01, the user: every plugin for the audio apps): written, for jalv-select. sha256 from GNOME's
  .sha256sum. Not built.
