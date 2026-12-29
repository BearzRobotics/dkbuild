# soundfont-upright-piano-kw

Upright Piano KW: a Kawai upright piano recorded in a living room by Gonzalo and Roberto for the FreePats project
(version 2022-02-21), the full SF2 (57 MB). CC0 1.0 (public domain dedication; cc0.txt installed as the licence).
FreePats' smaller "small" and "bright" variants (2019) are not packaged.

Upstream ships it only as a .7z, which dkbuild does not unpack: the archive is copied to /build/sources and install
unpacks it with 7zip's `7zz` (a host dependency). Installed in `/usr/share/soundfonts` with an AppStream add-on file
(extends org.musescore.MuseScore), so a software centre can offer it on MuseScore's page (docs/catalog.md).

## History (newest first)

- 20220221 r1 (2026-12-29, the user asked for it): first recipe. Not built.
