# musescore

MuseScore Studio 4: music notation editor. Built without the update check (`MUSE_MODULE_UPDATE=OFF`) and the crash
reporter (`MUSE_MODULE_DIAGNOSTICS_CRASHPAD_CLIENT=OFF`); the cloud module (musescore.com sign-in) stays on.

Sound: MS Basic, MuseScore 4's default soundfont, is in the source (share/sound/MS Basic.sf3) and installed in
/usr/share/mscore-4.7/sound; nothing is downloaded (`MUE_DOWNLOAD_SOUNDFONT=OFF`). Muse Sounds (Muse Hub) are not
free and not packaged.

Soundfonts: MuseScore looks for soundfonts in the user's folder (~/Documents/MuseScore4/SoundFonts, set in
Preferences) and in its own data folder. setup adds /usr/share/soundfonts, the usual folder for system-wide
soundfonts, to that list (audioconfiguration.cpp, one line, with a check), so the packages soundfont-generaluser-gs,
soundfont-fluid and soundfont-musescore-general appear in MuseScore's mixer once installed. A link into
/usr/share/mscore-4.7 would not do: its name changes with each minor version, and Qt's directory scan does not follow
linked folders.

## History (newest first)

- 4.7.8 r1 (2026-12-29): /usr/share/soundfonts is searched for soundfonts (the user asked for soundfont packages);
  install checks that MS Basic is installed (the old note that MS Basic was a separate download was wrong for 4.7.8:
  the source carries it). Notes moved to this file. Not built.
- 4.7.8 r1 (2026-12-17): 4.7.7 -> 4.7.8 (patch release).
