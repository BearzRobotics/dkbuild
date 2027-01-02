# solfege

GNU Solfege: ear training. Identify and sing intervals and chords, scales, rhythm dictation and tapping, melodic
dictation, cadences, tone in context; a learning tree of exercises and statistics. Plays its questions as MIDI.

## Version: 3.23.4 is a development release (opted in by the maintainer, 2027-01-01)

GNU Solfege numbers stable series even (3.22.x on ftp.gnu.org) and development series odd (3.23.x on alpha.gnu.org).
The last stable release, 3.22.2 (2013), is Python 2 with PyGTK 2: it cannot run on FenrirOS (no Python 2, no
PyGTK). The Python 3 / GTK 3 (PyGObject) port exists only in 3.23.x; 3.23.4 (2016-06-24) is the last release of
any kind, and it is what every distribution ships (Debian, Fedora, openSUSE, Gentoo, Nix, OpenBSD, Arch AUR, ...).
So this recipe uses a development release, against the "releases only" rule: **the maintainer opted this
package in** (2027-01-01: "yes, opt solfege in"). Move to a stable release if upstream makes one. Written 2027-01-01 at the user's request for singing/ear-training apps.

## Changes to upstream (seds in setup, each checked)

From Debian's patch set for 3.23.4-14 (sources.debian.org), which carries the distributions' fixes since upstream
stopped:
- mainwin.py: call `webbrowser.get()` before reordering `webbrowser._tryorder` (it is None until then since Python
  3.7, which crashes Solfege at start). Savannah bug 58876.
- mpd/lexer.py: `is 0` -> `== 0` (SyntaxWarning). Savannah bug 58875.
- `#!/usr/bin/python` -> python3 in parsetree.py and presetup.py.
- help/Makefile: xsltproc `--nonet` (the build is offline; DocBook comes from the catalogs).
- solfege.desktop: `Comment=` and `Keywords=` (upstream has neither; savannah bugs 58872 and 58873). Ours adds
  `singing;voice` to Debian's keyword list so that a software-centre search for those words finds it.

Not taken from Debian: the test-suite patches (python_3_13.diff, fix_gtk_label.patch, test-py-xvfb-run.patch: the
suite is not run here, it needs a display), set_gtk_version.diff (presetup.py already does
`gi.require_version("Gtk", "3.0")` before any GTK import on the program's path), the doc changes (itstool for the
translated manuals, the manual in /usr/share/doc), hidden_menubar, fix_css, lilypond and tex2any fixes, and
reproducible-build/honour_cppflags/autoconf_warnings (build-system details; configure is not regenerated here).

default.config: the default MIDI player and MIDI-to-WAV converter are TiMidity++, which is not in the tree. They
are set to FluidSynth with /usr/share/soundfonts/FluidR3_GM.sf2 (soundfont-fluid), both run dependencies. A user can
change them in Preferences. WAV playback stays `aplay` (alsa-utils). MP3/Ogg export uses `lame` / `oggenc` if
installed (optional; not run dependencies).

## Default audio output (2027-01-01, the user: apps use the system default in and out)

Upstream's default output is the external MIDI player `timidity -idqq` (not in the tree) and `aplay` for WAV. The
package's default MIDI player is `fluidsynth -ni -q FluidR3_GM.sf2` (seds above): FluidSynth 2.6's first audio
driver is ALSA with device `default`, i.e. PipeWire's default sink; `aplay` also plays to ALSA `default`. So notes
and WAV files go to the desktop's default output with no setting. The OSS sequencer module is built but is not the
default. Solfege records nothing.

## Build

- OSS sequencer module (`--enable-oss-sound`, swig + Python headers): musl has `<sys/soundcard.h>`, so it is built.
  It talks to /dev/sequencer, which needs the kernel's OSS emulation; the default is the external MIDI player.
- The tuner (`--enable-tuner`) stays off: upstream's help text calls the code dead ("it does not work"), and it
  needs FFTW 2's rfftw, not FFTW 3.
- ALSA sequencer output (solfege/soundcard/alsa_sequencer.py) needs pyalsa (the `alsaseq` module), not in the tree;
  it is a preference, not the default.
- Manual: the English HTML manual is built with xsltproc and docbook-xsl. The tarball has no HTML. The translated
  manuals (12 languages) need xml2po (gnome-doc-utils, long dead; Debian switched to itstool with its own patch):
  not built. The music-theory pages' example images are made with LilyPond, which is not in the tree: those images
  are missing from the manual. The man page is remade with txt2man (packaged for this).
- `make` serially: the default target generates files and then runs `make all` itself.
- No test suite run (needs a display).

## Add-on content (2027-01-01)

GNU Solfege has no separately released exercise or lesson packs; the exercises (lesson files) are all in the
tarball and installed. Sound comes from soundfont-fluid (a run dependency). Nothing else to package.

## Desktop entry

Upstream solfege.desktop: `Name=GNU Solfege`, `GenericName=Ear training`, no Comment, no Keywords. As installed
(after the seds above): `Comment=Ear training software`,
`Keywords=music;education;practice;intervals;chords;rhythm;scales;dictation;intonation;harmonic;sing;singing;voice;cadences`.

## History (newest first)

- 3.23.4 r1 (2027-01-01, the user: voice/singing apps): written. Development release, opted in by the
  maintainer. Not built.
