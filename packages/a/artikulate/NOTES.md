# artikulate

Artikulate (KDE Education, KDE Gear 26.12.0): a pronunciation trainer. The learner listens to a native speaker's
recording of a word or phrase, records their own and compares the two. Qt 6 / KF6 with a Kirigami (QML) interface,
plus artikulate_editor for course authors. Recording and playback go through QtMultimedia (the FFmpeg backend
in qt6-qtmultimedia), so the default input and output devices (PipeWire) are used.

Courses: the tarball carries only the language specifications (data/languages, compiled in as resources). The
courses themselves live in the artikulate-data repository (invent.kde.org/education/artikulate-data), which has
no tags or releases (last commit 2020): under AGENTS.md rule 6 it is not packaged. Users download courses in the
program through KNewStuff ("Get New Courses", artikulate.knsrc, provider autoconfig.kde.org), which stores them in
~/.local/share/artikulate/courses. A system-wide course package would need the maintainer to opt in a snapshot.

Known upstream issue (not fixed here): src/org/kde/artikulate/ProfileDetailsItem.qml still imports
QtQuick.Controls.Styles and uses TabViewStyle, Qt 5 modules that Qt 6 does not have, so that view (learner-profile
details in the profile selector) would fail to load; in 26.12.0 nothing else references ProfileSelector.qml (the only user of ProfileDetailsItem), so it looks like dead code, but it is compiled into the QML module (qmlcachegen may warn).

The two shared libraries (artikulatecore, artikulatelearnerprofile) are private to the program (no headers, no
CMake config installed; upstream: "internal library without any API or ABI guarantee"), so there is no -static
or -devel to ship. Handbook built with kdoctools. Tests not run (`!check`, BUILD_TESTING=OFF as in parley): the
autotests need a display and the QML stack. Desktop search words added: pronunciation;language;speaking;accent;
learning; (upstream's desktop file has no Keywords).

## History (newest first)

- 26.12.0 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
