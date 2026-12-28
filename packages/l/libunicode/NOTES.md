# libunicode

libunicode (Contour Terminal): Unicode algorithms (grapheme clusters, widths, scripts) with tables generated from the Unicode Character
Database. Needed by contour (>= 0.9.4). Added 2026-12-05. The UCD (17.0.0, UCD.zip) is a second source, unpacked into _ucd/ for the
table generator: the project's cmake would download it. Built twice, shared and static (the project builds one kind per run).

## History (newest first)

- 0.10.0 r1 (2026-12-28): 0.10.0 generates IDNA (UTS #46) tables from IdnaMappingTable.txt, which its cmake downloads;
  it is a third source (Unicode 17.0.0, the sha256 upstream's CMakeLists.txt expects), copied to _ucd/idna-17.0.0 and
  named with -DLIBUNICODE_IDNA_DIR. The world build failed at configure ("IdnaMappingTable.txt is required to generate
  the IDNA tables"). Not built.
- 2026-12-25: 0.9.5 -> 0.10.0 (upstream minor release; the pre-rebuild update batch).
