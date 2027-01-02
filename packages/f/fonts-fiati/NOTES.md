# fonts-fiati

Fiati, an OpenType music font (SMuFL-based, Private Use Area) whose glyphs are fingering diagrams for flute,
recorder, whistles, clarinet, oboe, bassoon, saxophone, xaphoon and tuba. Written as the font that
musescore-plugin-fingering-diagram draws with (it checks for the family "Fiati" and stops without it).

Version: v0.4.1 is the first Fiati whose glyphs have an advance width; MuseScore 3.7 and 4.x skip zero-width glyphs, so
v0.301 and older add blank diagrams there (fingering-diagram 1.8.0's README asks for v0.4.1 or newer).

Source: the release zip fiati-0.401.zip (built fonts, OFL.txt, FONTLOG.txt). The tag tarball holds only the UFO
sources, built with SIL's smith toolchain (smith, fontmake, psfufo, fontbakery), which is not in the tree; the built
OTF is what upstream ships and what its own MuseScore tests install. Only the OTF is installed, in
/usr/share/fonts/fiati (fontconfig finds it; MuseScore's Qt asks fontconfig).

GitHub marks every Fiati release "pre-release" (all of them were published again by the release tooling on
2026-12-11, 0.100 to 0.4.1). v0.4.1 is a version tag, the newest, and the one the plugin requires: counted as a
release here; the maintainer may decide otherwise (AGENTS.md rule 6).

Licence: SIL Open Font License 1.1 (OFL.txt). It is based on Bravura 0.93's fingering glyphs (also OFL).

## History (newest first)

- 0.4.1 r1 (2027-01-01, the user: every plugin for the audio apps): written as musescore-plugin-fingering-diagram's
  font. Not built.
