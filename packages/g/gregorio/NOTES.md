# gregorio

Gregorio 6.2.0 (2026-04-19, the latest release): the `gregorio` program turns GABC files (the text notation of
Gregorian chant, the format of GregoBase's scores, gregobase.net) into GregorioTeX, and GregorioTeX typesets them in
square notation with LuaLaTeX. Download a score from GregoBase as .gabc, then

    \documentclass{article}
    \usepackage{gregoriotex}
    \begin{document}
    \gregorioscore{score.gabc}
    \end{document}

and `lualatex --shell-escape` (or without it: `gregorio` is on TeX Live's restricted shell-escape list, which is on
by default). The reference manuals are in /usr/share/texmf-dist/doc/luatex/gregoriotex/ (GregorioRef.pdf).

The program is built without the version in its name (--disable-version-in-exe): TeX Live only lets GregorioTeX run
`gregorio`, and GregorioTeX falls back to that name. GregorioTeX and the program must be the same version; both come
from this package (TeX Live's own gregoriotex is not in texlive-basic, so there is no second copy). GregorioTeX's
LaTeX dependencies (luacolor, luamplib, luatexbase, xstring, metapost) are in texlive-basic from r3.

A command-line tool with no desktop entry: it is not in the Software app's catalog; `apk add gregorio`.

Licences (COPYING.md): GPL-3.0-or-later; the greciliae font OFL-1.1; the other fonts GPL-3.0-or-later with a font
exception (a document that embeds them is not thereby under the GPL).

GregoBase's scores themselves are not packaged: the nightly dump has no licence stated for the collection (asked
upstream, 2027-01-01).

## History (newest first)

- 6.2.0 r1 (2027-01-01, the user: Gregorian chant): written. Not built.
