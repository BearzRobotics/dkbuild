# mnemosyne

Mnemosyne: a spaced-repetition flash-card program (PyQt6 with QtWebEngine for the cards, matplotlib for the
statistics), with an optional sync server and a web server for reviewing in a browser. Built from the 2.11 tag
(2023-11-12, the latest release; upstream publishes only a Windows installer as a release asset).

Licences: Mnemosyne's code is AGPL-3.0 ("or any later version" in its text) with one extra provision: a derived
work that uses a non-trivial part of the code must show the name "Mnemosyne" (mnemosyne/LICENSE). That is an
attribution requirement, allowed by AGPL-3.0 section 7(b); a straight package keeps the name, so it is met.
openSM2sync (the sync protocol) is LGPL-3.0. Both licence files are installed. GitHub reports "NOASSERTION"
because of the extra paragraph.

Build: the .ui forms are compiled with upstream's pyuic6 wrapper (PyQt6.uic; it keeps Mnemosyne's own
translation calls), the translations with po/msgfmt.py, and `setup.py build` collects setup.py's package list;
the files are then installed by hand, because setup.py's data_files would put the toolbar icons in
/usr/pixmaps. The launcher looks for them at <script>/../../../pixmaps (right when run in the source tree,
"/pixmaps" when installed): a sed points it at /usr/share/mnemosyne/pixmaps. Sphinx API documentation (for
plugin writers) is not built. Tests not run (`!check`): the suite starts the sync and web servers on local ports
and runs long GUI-less sessions; not tried in the sandbox.

Dependencies written for it: python-legacy-cgi (its web server does `import cgi`, removed in Python 3.13; the
module compiles on 3.15 otherwise), python-webob (web server), python-gtts (Google pronouncer plugin),
python-google-trans-new (Google translator plugin; unmaintained scraper, see its NOTES.md). The pyproject's
other entries (sphinx, pytest, cherrypy) are development tools or unused: no module imports cherrypy, only
cheroot. apsw is not needed (its backend is commented out).

Servers: the sync server (port 8512) and web server (8513) are off by default in the configuration
(`run_sync_server`, `run_web_server` = False); the user turns them on in the program's settings and sets a
password there. Nothing is enabled by the package.

Desktop search words: flashcards;language;vocabulary;memory; added to upstream's Keywords.

## History (newest first)

- 2.11 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
