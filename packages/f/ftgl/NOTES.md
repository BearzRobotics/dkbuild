# ftgl

FTGL renders FreeType fonts in OpenGL (bitmap, pixmap, texture, outline, polygon, extruded fonts). The original
SourceForge project ended at 2.1.3~rc5 (2008, a release candidate); this is the maintained fork by Frank Heckenbach
(github.com/frankheckenbach/ftgl), release tag v2.4.0, the version Alpine, Arch and Debian ship. A tag archive, so
no configure: autoreconf first (the tree's autogen.sh only wraps autoreconf). Autotools rather than the CMake files:
only autotools installs ftgl.pc, which x42-plugins asks pkg-config for, and it builds the shared and static library
in one pass.

Needed by x42-plugins (balance.lv2's OpenGL UI; the plugin links libftgl.a statically, with libfreetype.a).

- FreeType 2.13.3 changed `FT_Outline.tags` to `unsigned char *`: three seds make FTContour and FTVectoriser take
  that type (upstream pull request #20, not in a release; Alpine carries it as gcc14.patch).
- The demos (demo/, not installed) are built only when GLUT is found; freeglut is not a builddep, so they are skipped.
  The unit tests (test/) need CxxTest and upstream's Makefile.am leaves them out ("does not build"): `!check`.
- HTML/PDF documentation only with doxygen and LaTeX (`--enable-doc`); not built.

## History (newest first)

- 2.4.0 r1 (2027-01-01, the user: Ardour plugins; for x42-plugins): written. Not built.
