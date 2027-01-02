# vamp-plugin-pyin

pYIN (Matthias Mauch, Centre for Digital Music, QMUL): a Vamp plugin for the fundamental frequency of monophonic audio
(a probabilistic YIN: several pitch candidates per frame, smoothed by an HMM), and note segmentation on top of it. It
is what Sonic Visualiser and Tony use for vocal pitch tracks: in Sonic Visualiser, Transform > Analysis by Category >
Pitch > pYIN: Smoothed Pitch Track / Notes. The same library also has the plain YIN plugin and "Local Candidate PYIN".

Release v1.2 (2020-02, the latest tag; GitHub c4dm/pyin, mirrored from code.soundsoftware.ac.uk). Built with upstream's
Makefile.linux64 against the system Vamp SDK (headers and libvamp-sdk.a, linked statically into the plugin, as Vamp
plugins are meant to be). Installed in /usr/lib/vamp with its .cat (categories) and .n3 (RDF description).

An AppStream add-on (files/org.fenriros.vamp.pyin.metainfo.xml) extends `sonic-visualiser` (its desktop file's name)
and `org.audacityteam.Audacity` (the name of Audacity 4's desktop file upstream,
buildscripts/packaging/Linux+BSD/org.audacityteam.Audacity.desktop.in; Audacity loads Vamp analysis plugins too; the
catalog's audacity record has no `id` until audacity is built again, so the pairing could not be checked there).

## History (newest first)

- 1.2 r1 (2027-01-01, the user: voice/singing apps; with sonic-visualiser): written. Not built.
