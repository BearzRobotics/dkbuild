# musescore-plugin-tin-whistle

John Gadsden's Tin Whistle Tablature plugin for MuseScore: adds a fingering diagram (a glyph of the "Tin Whistle Tab"
font, as staff text) under each note of tin whistle (D, C, B flat; with the extra instrument list also F, G, E flat)
and low whistle (D, F, G) staves, for a selection or the whole score. Enabled in Plugins > Manage plugins, then run
from Plugins > Composing/arranging tools (MuseScore ships new plugins disabled: nothing runs until the user turns it
on).

MuseScore 4: v4.2 (2024-04-22, the newest release) is the MuseScore 4 version of the plugin (title/categoryCode
properties), but it imports QtQuick.Dialogs 1.3 for its two message windows. MuseScore 4.4 moved to Qt 6, whose
QtQuick.Dialogs starts at 6.x (the tree's Qt 6.12 qmltypes export MessageDialog 6.3 and 6.10 only), so on MuseScore
4.4+ (the tree has 4.7.8) the import fails and v4.2 does not load. Upstream fixed this on its main branch in December
2024 ("fix for running on version 4.4"), with no release since. setup makes the same fix with a sed: the import goes,
and so do each dialog's `icon: StandardIcon.Warning` and `standardButtons: StandardButton.Ok` (Qt 5 dialog names), so
`MessageDialog` is the plugin API's own (registered in `MuseScore 3.0` by MuseScore's extapiv1.cpp: title, text,
detailedText, visible, open(), onAccepted; OK is its default button). Upstream's main imports Muse.UiComponents 1.0
too and changes the dialogs' text; neither is needed for the fix, so neither is taken. The rest of upstream's
unreleased changes (a refactor of the pitch tables, lyrics offset) are not taken either.

Font: the plugin needs the "Tin Whistle Tab" font by Blayne Chastain (TinWhistleTab.ttf, attached to upstream's
releases "for convenience"). Its terms (dev-notes.md): "free of charge for both personal and commercial use.
Distribution for a fee is not allowed. Please credit Blayne Chastain ...". No permission to modify and a no-fee
condition: not a free licence, so the font is NOT packaged (a decision for the maintainer). Without it the plugin
shows a message with the font's download address and does nothing; with the font installed by the user
(~/.local/share/fonts) it works.

Where MuseScore finds it: MuseScore 4 loads legacy (QML) plugins from the user's folder and from its data folder's
`plugins` (/usr/share/mscore-4.7/plugins on Linux), both scanned recursively for *.qml. Installed in
/usr/share/mscore-4.7/plugins/tin_whistle_tablature. The `4.7` follows MuseScore's minor version: a musescore 4.8 moves
the folder, and this recipe (and its test) has to follow. Cf. packages/m/musescore-plugin-fingering-diagram/NOTES.md.

all-whistles-v4.xml, upstream's MuseScore 4 instrument list with the extra whistles, is installed in
/usr/share/musescore-plugin-tin-whistle/ for the user to pick in Preferences > Score > Instrument list 2. Not
installed: all-whistles.xml (the MuseScore 2/3 list), the example scores.

Licence: GPL-2.0-only (LICENSE, and the plugin's header: "version 2 as published by the Free Software Foundation",
no "or later").

## History (newest first)

- 4.2 r1 (2027-01-01, the user: every plugin for the audio apps): written, with upstream's Qt 6 dialog fix as a sed.
  Not built.

- 2027-01-02, the user: ship it, with the font left to the user (its licence forbids sale and changes).
