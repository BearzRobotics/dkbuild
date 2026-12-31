# lilv

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/lilv/template.py cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

- 2026-12-17: meson is a build dependency now (it came from the base image, whose meson cannot run with the tree's python 3.15: "No module named mesonbuild").
- 2026-12-30: r6. The Python binding (`lilv.py`) opens the C library with ctypes as `liblilv-0.so`, the
  unversioned link that only lilv-devel installs, so `import lilv` failed without it ("Error loading shared
  library liblilv-0.so", found by dktest's modules check). The install now points it at the soname,
  `liblilv-0.so.0`, which lilv-libs ships (sed, checked by grep, and a test that the library is there). Not built.
