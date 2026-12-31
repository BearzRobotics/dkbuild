# avahi-ui

Avahi's GTK and Python parts: libavahi-ui-gtk3 (service browsing dialogs for
GTK programs), the bssh/bvnc/bshell browsers, avahi-discover and
avahi-bookmarks, the avahi Python modules, and the GObject introspection
data of libavahi-gobject. A separate recipe because building them in avahi
itself would make a cycle (cups builds against avahi, gtk+3 against cups),
as poppler-qt6 is split from poppler. The same avahi source, configured with
them on; only these parts are installed (the rest is avahi's).

- 2026-12-25: r3 (the user: build the parts that were left out): the service-type database (/usr/lib/avahi/service-types.db:
  service types by name, for avahi-browse and avahi-discover), which avahi builds only with Python and gdbm both on:
  python-gdbm writes it at build time and avahi-discover reads it through dbm. And the manual pages of these programs
  (thought to be shipped made; xmltoman off). Not built.
- 2026-12-31: r3 failed in the world at its own `test -f .../avahi-discover.1`: the 0.8 tarball ships most manual pages
  made, but avahi-discover.1 and bssh.1 only as XML (man/*.1.xml.in), and with xmltoman off they are not made. xmltoman
  is packaged now (hostdeps) and `--enable-xmltoman`, so every page is made from its XML; setup checks configure found
  it (`S["USE_XMLTOMAN_TRUE"]=""` in config.status: the automake conditional on). Not built.
- 2026-12-31: with xmltoman the build still made no bssh.1 or avahi-discover.1: man/Makefile.am adds them, and the
  bvnc.1 link, only under `if HAVE_GTK` (GTK 2), while bssh, bvnc and avahi-discover are built with GTK 2 or 3. setup
  changes the three conditions to HAVE_GTK2OR3 (sed; grep counts all three and that no `if HAVE_GTK` is left). The
  service-type database was made. Not built.
