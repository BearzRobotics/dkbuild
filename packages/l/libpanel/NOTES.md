# libpanel

libpanel (GNOME, Christian Hergert): dockable panels, frames, paned layouts and a grid of documents for GTK 4 and
libadwaita, the layout widgets of GNOME Builder. Zrythm 1.0 builds its main window with it (`libpanel-1 >= 1.0.1`).

Licence: LGPL-3.0-or-later for most of src/, GPL-3.0-or-later for four files (panel-session.c, panel-settings.c,
panel-layered-settings.c, panel-gsettings-action-group.h), so the library as a whole is under both (checked by their
SPDX lines, 1.10.4).

Zrythm's own wrap points at a fork (gitlab.zrythm.org/zrythm/libpanel-detach, branch zrythm_detach). Zrythm 1.0.0
calls only functions that upstream libpanel has (panel_widget_*, panel_frame_*, panel_dock_*_reveal_*,
panel_get_*_version; checked by grepping its src/ and inc/), and its "detach" feature is its own GSettings key,
so the upstream release is used.

Built shared and static (%meson's default_library=both: `library()` makes libpanel-1.a too), with introspection
and the Vala bindings as libadwaita's and gtksourceview5's recipes do. No API reference (gi-docgen is not packaged).

## History (newest first)

- 1.10.4 r1 (2027-01-01, the user: music apps; for zrythm): written. Not built.
