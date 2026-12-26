# Features switched off for now

Optional features stay ON, even heavy ones. A feature may be turned off only when it poses a serious
build problem, other distributions do not commonly enable it (or it cannot be had at all yet), and only
for now: it is written here with the reason, and in the recipe, so it can be brought back. (User policy,
2026-11-15.) Anything that is a choice between two backends, not a lost feature, is not listed here.

| Package | Switched off | Since | Why | To bring it back |
|---|---|---|---|---|
| iputils | international domain names in ping (`-DUSE_IDN=false`) | 2026-12-06 | it passes glibc's AI_IDN to getaddrinfo, which musl rejects: every ping failed with "Invalid flags" | a patch that converts the name with libidn2 before the lookup |
| gvfs | Google Drive backend (`-Dgoogle=false`) | 2026-11-16 | needs libgdata (not in the tree), and libgdata 0.18.1/0.19.0 needs libsoup 2.4; the tree has libsoup 3 only | package libsoup 2.74 beside libsoup 3, then libgdata (with `-Dgnome=false` or gcr-base-3, goa, gtk3), then `-Dgoogle=true` |
| libwebsockets | HTTP/3 and QUIC (`-DLWS_WITH_HTTP3=OFF`) | 2026-11-16 | with HTTP/3 on, libwebsockets switches its TLS backend to GnuTLS, and its public header then clashes with OpenSSL's in every program that uses OpenSSL (mosquitto, kismet) | build the library against GnuTLS in a second package name, or wait for upstream to keep the backends apart; then turn HTTP/3 on |
| libmemcached-awesome | manual pages (`-DBUILD_DOCS_MAN=OFF`) | 2026-11-16 | the manual's reStructuredText fails with this Sphinx/docutils ("Inconsistent title style: skip from level 2 to 4"), which stops the build | fix the title levels in docs/source/bin/common/note_*.rst (a patch), then turn the man pages on |
| gdb | translations (`--disable-nls`) | 2026-12-25 | gdb is not translated; the only catalogs it would install are bfd.mo and opcodes.mo, which binutils ships (a file conflict) | not needed |
| avr-binutils, avr-gcc, binutils-*-elf/-eabi, gcc-*-elf/-eabi, newlib-* | translations (`--disable-nls`) | 2026-12-25 | the catalogs have the native binutils' and gcc's names (bfd.mo, gcc.mo, ...): the packages would conflict | if they ever install under a target prefix |
| avr-binutils, binutils-*-elf/-eabi | debuginfod (`--without-debuginfod`) | 2026-12-25 | debuginfod servers carry the debug info of distribution packages, not of bare-metal firmware | not needed |
| libapparmor | Python and Perl bindings (`--without-python --without-perl`) | 2026-12-25 | FenrirOS uses SELinux; the library is there only because Lomiri programs link it, and the bindings are for AppArmor's own tools, which are not built | if AppArmor is ever offered |
| util-linux | translated manual pages (po4a) | 2026-12-25 | po4a (a Perl tool with several Perl modules) is not in the tree yet; the English pages and the program translations are built | package po4a |
| gegl | FFmpeg ops (`-Dlibav=disabled`) | 2026-12-25 | upstream's own default is off (meson_options.txt: "see: issue 324"); GIMP does not need them | when upstream turns them on |
| gegl | mrg (`-Dmrg=disabled`) | 2026-12-25 | mrg has no releases (git only); it is for the gegl program's UI | a release of mrg, or the maintainer opts a snapshot in |
| gegl | documentation (`-Ddocs=false`) | 2026-12-25 | the GEGL website (HTML operation reference), not manual pages | if wanted offline |
| libidn | C# API (`--disable-csharp`) | 2026-12-25 | needs Mono's compiler at build time; nothing in the tree uses it (the Java API is built) | a program that needs it |
| libieee1284 | Python bindings (`--without-python`) | 2026-12-25 | the module is written for the Python 2 C API (PyString_FromString) and does not build with Python 3 | a port |
| util-linux | Python libmount (`--disable-pylibmount`) | 2026-12-25 | a cycle: python builds against util-linux (util-linux-bootstrap) | a recipe of its own, as python-gdbm, if a program needs it |
| poppler-qt5, poppler-qt6 | GObject introspection (`-DENABLE_GOBJECT_INTROSPECTION=OFF`) | 2026-12-25 | it belongs to poppler-glib, which the poppler recipe builds with introspection; these build only the Qt binding | not needed |
| audit | Go bindings (`--with-golang=no`) | 2026-12-25 | they are one source file copied into `/usr/lib/golang/src/pkg`, the GOPATH layout Go modules no longer read; a Go program uses a module instead | package it as a Go module, if a program needs it |
| audit | AppArmor support (`--with-apparmor=no`) | 2026-12-25 | FenrirOS uses SELinux, not AppArmor (a platform choice) | only if AppArmor is ever offered |
| vtk | the system HDF5 (`-DVTK_MODULE_USE_EXTERNAL_VTK_hdf5=OFF`: VTK's bundled copy is used) | 2026-11-24 | configure stops at "Could NOT find HDF5 (missing: HDF5_HL_LIBRARIES)" although the tree's hdf5 ships libhdf5_hl; the cause is not found yet | find what FindHDF5 searches for in the build root (kept-root run), then set it to ON |

## Tests and developer parts left out

Not features of the installed software (except the last row's optimisation); listed so that nothing is left out
unrecorded. Each recipe explains its own.

| Package | Left out | Since | Why |
|---|---|---|---|
| julia | LLVM's bundled benchmarks (`-DLLVM_INCLUDE_BENCHMARKS=OFF`): a developer tool, not installed | 2026-11-25 | they stop this clang (`-Werror`, a C2y extension) |
| dbus-cpp | building its test programs (they were not run) | 2026-11-25 | one does not link (a symbol hidden by `-fvisibility=hidden`) |
| cmark-gfm | one example of the upstream test file ("Footnote reference labels are href escaped"); the other tests run | 2026-11-25 | the release's parser does not give the expected output; cause not traced |
| bibletime | link-time optimisation | 2026-11-25 | the thin-LTO link crashes; the recipe already said `!lto`, the project turned it back on |
| openshadinglanguage | five fast-math settings on LLVM 23 | 2026-11-25 | LLVM 23 removed them; generated shader code may be less optimised |
| systemd-boot | SELinux (`-Dselinux=disabled`), with the rest of systemd | 2026-12-25 | the recipe builds only the boot loader, bootctl and ukify from the systemd tree; the option is for systemd's own services, which are not built |
| gobject-introspection | SELinux, sysprof, libmount and libelf in its private GLib | 2026-12-25 | that GLib is built under /tmp only to run the build and is not installed; the system's glib has SELinux on (r3) |
