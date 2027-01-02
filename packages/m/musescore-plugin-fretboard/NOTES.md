# musescore-plugin-fretboard

Dmitri Ovodok's Fretboard plugin for MuseScore: a guitar fretboard panel docked at the bottom of the score view
(beside the piano keyboard) that shows the selected notes and chords on the strings, edits their fret, and adds notes
by clicking a fret in note input mode. It reads the strings, frets and tuning from the staff's instrument (guitars,
bass, other fretted instruments). Enabled in Plugins > Manage plugins, then opened from Plugins > Note input
(MuseScore ships new plugins disabled: nothing runs until the user turns it on).

MuseScore 4: 0.6.1 (2026-07-10) supports MuseScore 3.3 to 4.x; 0.5.0 added MuseScore 4, 0.6.0 MuseScore 4.4 (Qt 6).
Its `//4.4 title:`/`categoryCode:` header comments are what MuseScore 4.4+ reads before running it. On 4.4+ it builds
its panel from MU44FretboardDockPanel.qml, a `Muse.Dock` DockPanelView added to the Notation page; MuseScore 4.7.8
(the tree's) still has that QML type (src/framework/dockwindow/qml/Muse/Dock/dockpanelview.h) and the Notation page's
properties it uses (horizontalPanelsGroup, horizontalPanelDropDestinations, horizontalPanelMin/MaxHeight,
pageModel.pianoKeyboardPanelName()). That is MuseScore's internal UI, not the plugin API, so a later MuseScore can
break it; not run here (no display in the build or the tests).

Where MuseScore finds it: MuseScore 4 loads legacy (QML) plugins from the user's folder (~/Documents/MuseScore4/Plugins)
and from its data folder's `plugins` (appDataPath() + "/plugins", /usr/share/mscore-4.7/plugins on Linux), where its
own plugins are; both are scanned recursively for *.qml. Installed in /usr/share/mscore-4.7/plugins/fretboard. The `4.7`
follows MuseScore's minor version: a musescore 4.8 moves the folder, and this recipe (and its test) has to follow. Cf.
packages/m/musescore-plugin-fingering-diagram/NOTES.md.

Every *.qml of the repository is installed in that folder, as upstream's install instructions say (copy the folder):
Fretboard.qml is the plugin, the others are components it loads (FretboardComponent, the MU40* files for MuseScore
4.0-4.3, the MU44* files for 4.4+). MuseScore's scan takes every .qml that mentions "MuseScore" as a plugin, so the
plugin manager may list the component files too, as it does for a user's install from upstream; only "Fretboard"
is the one to enable. Not changed (the same as upstream's install).

Licence: MIT (LICENSE).

## History (newest first)

- 0.6.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
