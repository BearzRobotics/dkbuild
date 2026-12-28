# reversal-icon-theme

Reversal icon theme (macOS-like) by yeyushengfan258: the project has
no tags or releases, so this pins the latest commit 2c81222 (2026-03-17); version is the
commit date. Source: github.com/yeyushengfan258/Reversal-icon-theme (GPL-3.0).
upstream's install.sh needs bash, so its steps are re-implemented below in POSIX sh,
for "-t all" (default + 11 colours, each with a -dark variant; the colour variants are
slimmed down to inherit the default theme, see install_reversal_colour); gtk-update-icon-cache is
not run (no icon cache is shipped; themes work without one) and the symlinks are relative.
The theme's index.theme inherits breeze (breeze-icons) and hicolor.

## History (newest first)

- 20260317 r2 (2026-12-28): the icon links that lead nowhere (folder-green.svg -> green-folder.svg and the other colour
  variants, in the themes that lack the target) are removed after install; dktest on the test machine found them in
  Reversal-black-dark and others. Not built.
