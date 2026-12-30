# prusaslicer

PrusaSlicer with the system's libraries. Three small ones it pins (heatshrink, libbgcode, its NanoSVG fork) are built into a private prefix from the recipe's other sources and linked in.

- 2026-12-17: 2.9.7 -> 2.9.8 (patch release); pinned heatshrink, libbgcode and NanoSVG commits are unchanged in its deps/.
- 2026-12-30: Eigen is 5.0.1 now, and its `Eigen3ConfigVersion.cmake` matches
  a single requested version only within that version's components, so
  `find_package(Eigen3 3.3.7 REQUIRED)` would fail as ceres' did. The setup
  asks for the range `3.3.7...5` (sed, checked by grep). Not built.
