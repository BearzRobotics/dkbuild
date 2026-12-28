# mangohud

The release's -Source tarball carries its meson subprojects (imgui, implot,
vulkan-headers), so nothing is downloaded.

## History (newest first)

- 0.8.4 r2 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`)
  name python3 after install, followed by a check that none is left. FenrirOS installs python3 only; dktest on the test
  machine found /usr/bin/mangoplot. Not built.
