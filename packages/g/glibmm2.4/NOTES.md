# glibmm2.4

glibmm's 2.66 series: the C++ bindings for GLib with API version 2.4 (glibmm-2.4, on sigc++-2.0), which gtkmm 3
and the other GTK 3 C++ bindings use. glibmm 2.68 and later (the `glibmm` recipe) are API 2.68, on sigc++-3.0.

The recipe began as a draft imported from Chimera Linux cports (cports is BSD-2-Clause, Copyright (c) Chimera
Linux contributors).

## History (newest first)

- 2.66.10 r2 (2026-12-30): back on 2.66.10, as built. The update batch (2026-12-25) had moved it to 2.90.0, which
  is glibmm's other API (it needs sigc++-3.0: "Run-time dependency sigc++-3.0 found: NO" in the world), and changed
  patches/tests.patch to match; both are restored. upstream.toml keeps it on the 2.66 series. Built (r2 is the
  package in the repository).

package.toml keeps its old header comment for now: it is byte for byte the built r2 recipe, and editing it (even a
comment) would mark it changed and rebuild it for nothing. Move the header here with the next real change.
