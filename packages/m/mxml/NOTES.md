# mxml

Mini-XML (Michael R Sweet): a small C library that reads, writes and edits XML files and strings. Needed by
ZynAddSubFX and Yoshimi (their instrument banks, presets and state are XML).

## Source

Release v4.0.7 (2026-11-27), the latest; the release tarball from GitHub michaelrsweet/mxml (the same tree as the
tag, with configure generated).

## Decisions

- **Mini-XML 4 is installed as upstream installs it**: `libmxml4.so.2`, `libmxml4.a`, `/usr/include/libmxml4/mxml.h`
  and `mxml4.pc` (configure's default `--enable-libmxml4-prefix`). Version 4 changed the API (load/save options
  objects, new node types), so upstream names it apart from Mini-XML 3 (`libmxml.so.1`, `mxml.pc`); a program written
  for 3 fails to build against 4 rather than misbehaving. Yoshimi 2.3.6.6 looks for `mxml4` first; ZynAddSubFX 3.0.6
  carries upstream's "Support MXML4" commit (cf. packages/z/zynaddsubfx/NOTES.md). No mxml 3 package: nothing needs it.
- Shared and static libraries (rule 4): configure installs `libmxml4.a` with the shared library unless
  `--disable-static`; dkbuild puts it in mxml-static, the header and .pc in mxml-devel.
- Threads are on (configure's default: pthread for the per-thread global data).
- `make test` is upstream's test (testmxml on test.xml, saved and reloaded by stdio, file descriptor and string and
  compared).
- Checked on the host (outside dkbuild, in a scratch copy): configure, make and `make test` pass with clang and musl.

## Licence

Apache-2.0 with an optional exception for combining with GPLv2/LGPLv2 software (NOTICE), which has the same wording
as the LLVM exception; SPDX `Apache-2.0 WITH LLVM-exception`, as Fedora records it. LICENSE and NOTICE go to
/usr/share/licenses/mxml/.

## History (newest first)

- 4.0.7 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
