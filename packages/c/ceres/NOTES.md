# ceres

Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/ceres/template.py cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.

- 2026-12-30: r3. Eigen is 5.0.1 now. Its `Eigen3ConfigVersion.cmake` matches a
  single requested version only within that version's components ("3.3"
  accepts 3.3.x, not 5.0.1), so ceres' `find_package(Eigen3 3.3 REQUIRED)`
  failed ("The version found is not compatible with the version requested").
  The setup asks for the range `3.3...5` (sed, checked by grep). Not built.
