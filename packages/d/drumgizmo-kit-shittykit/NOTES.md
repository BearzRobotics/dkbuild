# drumgizmo-kit-shittykit

ShittyKit by Herr Doktor Sardonicus: a Stagg kit (18" kick, snare, 12" tom, 14" floor tom, old cast cymbals) in DrumGizmo's old fixed-velocity format (still loads; bleed control works). 8 channels: close mics, overheads and an M/S room pair. Folk-rock to heavy rock, "definitely not a metal kit". 370 MB download, 546 MB installed.

The author's readmefirst.txt adds wishes beyond CC BY 4.0: leave the archive's files unchanged, describe
modifications in that file, keep the original wav/xml files with any converted bank. The licence is CC BY 4.0
(licence.html), and these are requests on top of it; the package honours the wishes anyway by installing every file unchanged and in place
(photos and the Reaper project "Shittykit dg.rpp" included) and copying licence.html and readmefirst.txt to
/usr/share/licenses. The maintainer may want to read readmefirst.txt.

Installed in /usr/share/drumgizmo/kits/ShittyKit/ (the zip's own top directory; drumgizmo's GUI file browser starts in
/usr/share/drumgizmo/kits on FenrirOS; upstream has no system kit directory of its own). Load one of the kit's
drumkit *.xml files as the drumkit and the matching midimap*.xml as the MIDI map.

Version: 1.2, from the download's file name (the kit's files do not state one), which counts as a release.

Licence: CC-BY-4.0 (the kit's licence.html: "licensed under a Creative Commons Attribution 4.0 International License", and the kit's wiki page). The recipe checks the licence line (and the version where the
kit states it). files/LICENSE records the source, the credits and the attribution the kit's page asks for.

An AppStream add-on (files/org.fenriros.drumgizmo.*.metainfo.xml) offers it on the pages of the programs that run
DrumGizmo's LV2 plugin: ardour9, carla, lmms, org.zrythm.Zrythm (Gjallar), as drumgizmo's own add-on does.

Size: the build unpacks the whole zip and moves it into the package; the build directory, the package tree and the
apk need about the unpacked size each at some point (wav data hardly compresses further). Not for ISO images.

## The DrumGizmo kits (surveyed 2027-01-01)

From https://www.drumgizmo.org/wiki/doku.php?id=kits (page last changed 2017-04-29), each kit's page, and the listing
of https://drumgizmo.org/kits/. Sizes from HTTP Content-Length; "unpacked" is the zip's central directory.
All five main kits and the Sommerhack kit are CC-BY-4.0 by their pages (DRSKit's and CrocellKit's README.md say so too).

| Kit | Version (date) | Download | Unpacked | Versioned file | Packaged |
|---|---|---|---|---|---|
| CrocellKit | 1.1 (July 2018) | CrocellKit/CrocellKit1_1.zip, 5.6 GB (5,646,502,341 B) | 9.0 GB | yes | drumgizmo-kit-crocellkit |
| DRSKit | 2.1 (August 2018) | DRSKit/DRSKit2_1.zip, 2.8 GB (2,803,397,710 B) | 4.3 GB | yes | drumgizmo-kit-drskit |
| MuldjordKit | 3.0 (file 2018-11-28) | MuldjordKit/MuldjordKit3.zip, 2.5 GB (2,536,576,789 B) | 3.9 GB | yes | drumgizmo-kit-muldjordkit |
| The Aasimonster | 2.1 (file 2018-11-28) | Aasimonster/aasimonster2_1.zip, 2.4 GB (2,416,291,882 B) | 3.2 GB | yes | drumgizmo-kit-aasimonster |
| ShittyKit | 1.2 (file 2019-10-18) | ShittyKit/ShittyKit1_2.zip, 370 MB (369,655,148 B) | 546 MB | yes | drumgizmo-kit-shittykit (old fixed-velocity format, still loads) |
| Sommerhack 2016 (fun kit: claps, chair, log, glass...) | none (2016-08-29) | sommerhack-kit.zip, 12 MB | 13 MB | no (unversioned file name) | no |

MuldjordKit's page adds (since January 2021) that album credits, where there are any, must say "Drum samples
provided by DrumGizmo.org". The others ask for an attribution wherever other credits are given.

Not on the wiki's list (not packaged; licence not stated where found): CrocellKit_Stereo_MIX.rar (561 MB, a stereo
downmix by Henry Järvinen, rar), artstar-beta.zip (2.2 GB, 2015, a beta), snare-position.zip (307 MB, 2021),
3rdparty/SalamanderKit.tar.xz (361 MB, 2016), Bass_TRBX_304/ (a bass guitar, 2023), test-kit.tar.gz.

Every versioned kit with a clear free licence is packaged (the maintainer, 2027-01-01: the large downloads are opted in).
sha256 of each download: computed from a complete download whose md5 matched the one on the kit's page.

## History (newest first)

- 1.2 r1 (2027-01-01, the user: Ardour plugins, Sitala and DrumGizmo): written. Not built.
