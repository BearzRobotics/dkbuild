# musescore-plugin-fingering-diagram

Eduardo Rodrigues' Fingering Diagram plugin for MuseScore: adds a fingering chart (a Fiati font glyph, as a
Fingering element) under each note of flute, piccolo, recorder, tin and low whistle, saxophone, xaphoon, clarinet and
tuba staves, for a selection or the whole score. MuseScore 4 lists it under Plugins > Composing/arranging tools once
it is enabled in Plugins > Manage plugins (MuseScore ships new plugins disabled: nothing runs until the user turns it
on).

MuseScore 4: 1.8.0 (2026-12-11) supports MuseScore 3.2.1 to 4.x, with the 4.4+ header comments (`//4.4 title:`,
categoryCode, thumbnailName) that MuseScore reads before running a plugin, and upstream's end-to-end tests run it
headless against MuseScore Studio 4.7.8's AppImage, the version in the tree. It imports only QtQuick, QtQuick.Window
and MuseScore 3.0 (no QtQuick.Dialogs 1.x, which Qt 6 and so MuseScore 4.4+ no longer have).

Font: it draws with Fiati and needs v0.4.1 or newer on MuseScore 3.7+/4 (older Fiati glyphs have no advance width
and MuseScore draws them blank): packaged as fonts-fiati, a rundep.

Where MuseScore finds it: MuseScore 4 loads legacy (QML) plugins from two folders, the user's
(~/Documents/MuseScore4/Plugins, a setting) and its data folder's `plugins` (ExtensionsConfiguration::
pluginsDefaultPath(), appDataPath() + "/plugins"; appDataPath() is <bin>/../share/mscore-4.7 on Linux), where its own
plugins (note_names, tuning, lilyrics...) are. Both are scanned recursively for *.qml. So the plugin is installed in
/usr/share/mscore-4.7/plugins/fingeringdiagram (the folder name of upstream's release zip; MuseScore's plugin id is
the path below the plugins folder, so it is the same id as a user install). There is no version-free system folder:
the `4.7` follows MuseScore's minor version, and a folder link would not do (the musescore recipe's NOTES.md: Qt's
directory scan does not follow linked folders). When musescore goes to 4.8, this recipe's path changes with it (and
the test's); a version-free folder added to musescore (like its /usr/share/soundfonts line) would end that.

Source: the v1.8.0 tag tarball. The release zip has the same qml, png, LICENSE and README; the tarball also has
upstream's sample score, installed in /usr/share/doc for the test. Not installed: fingering.ods (the author's
fingering table), the e2e test harness (Docker).

Licence: GPL-3.0 (LICENSE; no "or later" statement in the code or README, so GPL-3.0-only).

## History (newest first)

- 1.8.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
