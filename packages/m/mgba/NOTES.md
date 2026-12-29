# mgba

mGBA: Game Boy Advance (and Game Boy / Game Boy Color) emulator, MPL-2.0. Builds the Qt 6 interface (`mgba-qt`), the
SDL 3 frontend (`mgba`) and the libmgba library. Qt Multimedia gives the Qt interface its sound and camera paths; Qt's
LinguistTools (qt6-qttools) build its translations.

## History (newest first)

- 0.11.0 r1 (2026-12-28): 0.10.5 -> 0.11.0 (upstream's release of 2026-12-24; the upstream check had read a stray tag
  as "2"). 0.11 has the Qt 6 interface that 0.10 lacked, so it is built now (`-DBUILD_QT=ON -DFORCE_QT_VERSION=6`, with
  a check that mgba-qt is installed), and SDL 3 instead of sdl2-compat (0.11's default). 0.11 asks for CMake 3.12, so
  `CMAKE_POLICY_VERSION_MINIMUM` is no longer needed. New optional features in 0.11, on: FreeType (font
  rendering for Lua scripts) and json-c (the scripts' storage API). Not built.
- 0.10.5: SDL frontend and libmgba only; 0.10 had a Qt 5 interface only, so the Qt GUI was off until the Qt 6 release.
