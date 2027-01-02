# libinstpatch

libInstPatch (Element Green, the Swami project): a GObject library for instrument files. It reads and writes
SoundFont 2 (SF2), DLS 2, GigaSampler and Spectralis SLI files as object trees, converts between them and loads
audio samples through libsndfile. Swami is built on it; MusE uses it optionally (its DSSI/fluidsynth soundfont
support). Built here: `libinstpatch-1.0.so.2` and `libinstpatch-1.0.a`, the headers in
/usr/include/libinstpatch-2, `libinstpatch-1.0.pc`, and the GObject introspection data (Ipatch-1.1.gir and its
typelib).

## Source

Release v1.1.8 (2026-10-18), the latest; the GitHub tag archive (no other release archive).

## Decisions

- **Static library**: CMake builds one kind per tree (`BUILD_SHARED_LIBS`), so a second tree, build-static, makes
  libinstpatch-1.0.a (PIC), as packages/c/cmark does. libinstpatch-1.0.pc names glib and sndfile in `Requires`, so
  `pkg-config --static` finds what the archive needs.
- **Introspection**: on (`INTROSPECTION_ENABLED`, off by upstream's default) for the shared library; the build runs
  upstream's gir_prog (it calls ipatch_init) under g-ir-scanner. Not in the static tree.
- **API reference**: gtk-doc is not packaged; `GTKDOC_ENABLED` stays off (documentation only).
- **Tests**: upstream's tests/ are old Python scripts and two C programs not wired into CMake (no `add_test`), so
  there is no check step. utils/riff_dump is built but not installed (upstream installs nothing from utils/).
- **musl/clang**: every libinstpatch/*.c compiled with `clang -march=x86-64` on the host (FenrirOS musl) against the
  repository's glib and libsndfile headers, with no errors (only the final link failed, with no libraries there).
  The locale code uses newlocale/uselocale (POSIX, in musl); `xlocale.h` is not there and is only included when found.
- **CPU flags**: none set by upstream (the GCC-only block adds -O2 and warnings; clang does not enter it).

## Licences

LGPL-2.1-only ("restricted to version 2.1 of the LGPL only", COPYING).

## History (newest first)

- 1.1.8 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
