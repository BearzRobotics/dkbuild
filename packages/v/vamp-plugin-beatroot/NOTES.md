# vamp-plugin-beatroot

BeatRoot (Simon Dixon's beat tracker, ported from Java to a Vamp plugin by Chris Cannam, Queen Mary University of
London): marks the beats of a recording; multiple agents follow tempo hypotheses from an onset analysis and the best
one wins. Parameters for pre- and post-margins and the allowed tempo change.

Release v1.0 (2013-12-06, the latest release tag; `mirex2013` is an evaluation tag; GitHub c4dm/beatroot-vamp).
Built with upstream's Makefile.linux unchanged: it links `-Wl,-Bstatic -lvamp-sdk` after the build's LDFLAGS, which
finds the system's libvamp-sdk.a (its `-L../vamp-plugin-sdk` does not exist and is ignored), and compiles with
`-fPIC -O3 -Wall` (no CPU flags).

Licence: GPL-2.0-or-later (COPYING, file headers).

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3`: the beats output is a list of
instants, which Audacity 3 makes a label track (Analyze menu). Not `tony`.

Test (test.toml): the beats of a 120 bpm click track are 0.50 s apart on average. Run against a plugin built on the
workstation with the recipe's command (clang, libc++, musl, the Vamp SDK from repo/). The package itself is not built.

## History (newest first)

- 1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
