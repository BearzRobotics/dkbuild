# dkde-devel

A meta package: it installs no files, only what building DKDE from its source tree needs, so that any
FenrirOS machine can be made ready to work on DKDE with `apk add dkde-devel`.

The list is the union of the `hostdeps` and `builddeps` of the four recipes built from the dkde
tarball: `dkde`, `dkde-compositor`, `dkde-wm` and `dkde-xcomp`, plus `git` to clone the tree.

The Zig dependencies (zig-gobject bindings, zig-wayland, dkconsole, pdf-zig, dkman, toml-zig) are not
packages: they come with the source (`zig-pkg/` in the release tarball, or `zig build --fetch` in a
checkout), so they are not listed.

Keep this list in step with those four recipes: when one of them gains a build dependency, add it
here and bump the release.

Not here: what the built programs need at run time (dksh, wl-clipboard, labwc...); a machine for DKDE
work normally has the desktop installed (`desktop-dkde` or `desktop-dkde-core`).

## History

Newest first.

- 2026-12-27: new (the user: "a dkde-devel meta package that brings in all dependency that dkde needed
  to build against", to make other computers ready for DKDE work). Not built.
