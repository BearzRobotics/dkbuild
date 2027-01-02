# ultrastar-songs-libre

The "libre" UltraStar song pack, version 3 (5 MB zip). Of its two songs only Joshua Morin, "On the run", is
packaged: music, lyrics and art under CC-BY-SA-2.5 (its LICENSE file). The other song, Thor's "Free Software Song",
is left out: its README names the recording's source (gnu.org/music) but no licence, and gnu.org lists Thor's
recording without one either (2027-01-01), so its licence is unclear.

Installed unchanged in /usr/share/ultrastardx/songs/libre (UltraStar Deluxe's song folder; it scans it recursively), with a
link /usr/share/games/ultrastar/songs/libre -> ../../../ultrastardx/songs/libre for performous (one of its default song
folders; its scan follows directory links). An AppStream add-on file (files/org.fenriros.songs.UltraStarLibre.metainfo.xml, extends the catalog ids
`performous` and `ultrastardx`, i.e. their desktop file names) lets the software centre offer it on both apps' pages.
Source: the Performous project's repackaging on SourceForge, linked from performous.org "Free Songs" (web repository
performous/web, htdocs-source/songs.txt). Each song folder carries its licence file, installed in
/usr/share/licenses/ultrastar-songs-libre/.

## History (newest first)

- 3 r1 (2027-01-01, the user: song packs for the singing apps): written. Not built.
