# lv2lint

Hanspeter Portner's (Open Music Kontrollers) lv2lint: a command-line checker for LV2 plugins. Given plugin URIs it
loads each plugin through lilv, instantiates and runs it, and checks its metadata, ports, parameters, presets, state
and UIs against the specification and good practice (PASS/NOTE/WARN/FAIL items; `-E warn` makes warnings errors).
A developer tool; the other Open Music Kontrollers recipes (sherlock-lv2, moony-lv2, midi-matrix-lv2, vm-lv2,
eteroj-lv2) use it in their check and in their test.toml.

For the user's request (2027-01-01): every plugin for the audio apps (docs/audio-plugins.md, batch 20).

## Source

0.16.2 (2022-04-15) is the newest tag (`git ls-remote`, 2027-01-02; master has later commits, not released). The
tarball is the forge's archive of the tag (git.open-music-kontrollers.ch now redirects to git.ventosus.ch; upstream
signs these archives in `refs/notes/signatures/tar.gz`). `subprojects/mapper.lv2` (the URID map) is in the tarball
(git subtree).

## Licences

lv2lint and mapper.lv2 are REUSE-annotated: Artistic-2.0 for the code, CC0-1.0 for build files and docs, MIT for
mapper.lv2's src/mum.h (compiled in), BSD-3-Clause only for mapper.lv2's test/random.c (a test, not installed).
Installed: Artistic-2.0.txt and MIT.txt from LICENSES/.

## Build choices

- meson, with all three optional groups of checks built:
  - `elf-tests` (libelf, elfutils): the plugin's exported symbols and the libraries it links;
  - `x11-tests` (libX11): instantiating X11 UIs; skipped at run time when there is no display;
  - `online-tests` (libcurl): checks that the URLs in the metadata exist. They run only with `-o` on the command
    line as well ("double opt-in", README), so by default lv2lint makes no network requests.
- meson.build sets `b_lto=true` as a default option (kept, as upstream builds it; mold links LTO objects through
  LLVMgold.so, which llvm-clang ships since llvm r2: packages/l/liblc3 went through this).
- CPU flags: none.
- No upstream source is changed: built on the host with clang against the repository's -devel packages (2027-01-02,
  not a dkbuild build) with no change; `meson test` (mapper.lv2's six thread tests) passed, and lv2lint then checked
  the batch's other plugins (all pass with `-E warn` when the LV2 specification is on LV2_PATH).
- test.toml: lints lv2's eg-amp example and looks for two PASS items.

## History (newest first)

- 0.16.2 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
