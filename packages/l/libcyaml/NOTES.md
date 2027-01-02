# libcyaml

LibCYAML (Michael Drake): reads YAML into C structures and writes them back, driven by a schema the program
describes in C. Built on libyaml. Zrythm 1.0 stores its projects and settings with it (`libcyaml >= 1.2.0`).

Built with upstream's Makefile (no configure): `make` makes both libcyaml.so.1 and libcyaml.a, `make install` installs
both with headers and libcyaml.pc. `make test` runs the unit tests against both libraries. PKG_CONFIG is not set in the
Makefile's environment, so it links libyaml with a plain `-lyaml` (its fallback), the same library.

Zrythm's own wrap points at a fork (gitlab.zrythm.org/zrythm/zrythm-libcyaml, branch master) that adds a meson
build; Zrythm asks only for libcyaml >= 1.2.0 from the system, so the upstream release is used.

## History (newest first)

- 1.4.2 r1 (2027-01-01, the user: music apps; for zrythm): written. Not built.
