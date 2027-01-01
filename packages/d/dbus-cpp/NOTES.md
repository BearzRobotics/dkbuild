# dbus-cpp

D-Bus C++ binding (Lomiri): its tests are part of the build (gtest). Ubuntu Touch / UBports (Lomiri) component, version 5.0.6. Recipe written after Alpine
Linux's testing/dbus-cpp (MIT-licensed APKBUILD and patches; the software's licence is LGPL-3.0-only).
Not built (queued, wip/queue): expect first-build fixes.


- r5 (2027-01-01): r4 was linked with the build machine's mold 3.0.0 (mold became the default linker on
  2026-12-25), which drops every vtable that an `extern "C++"` pattern in a version script exports (symbols.map here:
  `vtable?for?core::*`-style patterns): the library exported 0 vtables where r3 (lld) exported 5, so programs
  that derive from its classes failed to link (biometryd: undefined vtable). The build machine has mold 3.1.0 now,
  which exports them. No change to the recipe. Not built.
