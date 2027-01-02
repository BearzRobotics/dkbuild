# rubberband

2026-12-17: meson is a build dependency now (it came from the base image, whose meson cannot run with the tree's python 3.15: "No module named mesonbuild").
Imported from Chimera Linux cports: /tmp/claude-1000/-stuff-git-dkbuild/d8b7a1e7-c48c-4fe9-b3a3-e71798cac65d/scratchpad/cports-full/main/rubberband/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
DRAFT, made by `dkbuild import-cbuild`: review every "TODO(cbuild)" and the
dependency names (they are Chimera's) before building.

The LADSPA, LV2 and Vamp plugins and the `rubberband` command are `enabled` (r6), not meson's `auto`: with `auto` a
missing SDK would drop them silently. They are what the audio apps load (the pitch shifter in Ardour, Audacity and
Carla; the Vamp plugin in Sonic Visualiser); docs/audio-plugins.md.

## History (newest first)

- 4.0.0 r6 (2027-01-01): plugins and the command line `enabled` instead of `auto`; header moved to this file. Not built.
