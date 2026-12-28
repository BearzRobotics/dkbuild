# snappy

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/snappy/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.

## History (newest first)

- 1.3.1 r2 (2026-12-28): RTTI on: setup deletes CMakeLists.txt's -fno-rtti. Without it libsnappy exported no typeinfo
  for snappy::Sink and snappy::Source, and rocksdb (and so stalwart) failed to load on the test machine ("Error
  relocating librocksdb.so.11: _ZTIN6snappy4SinkE: symbol not found"). Not built.
- 2026-12-25: 1.2.1 -> 1.3.1 (upstream minor release; the pre-rebuild update batch).
